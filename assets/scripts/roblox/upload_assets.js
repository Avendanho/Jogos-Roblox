/**
 * Roblox Open Cloud Asset Upload Script (Assets API v1)
 * Uploads exported GLB meshes to Roblox via Open Cloud API with:
 *   - Automatic API key introspection & creator userId resolution
 *   - Spec-compliant multipart/form-data (`request` JSON + `fileContent` binary)
 *   - Asynchronous operation polling (`GET /assets/v1/operations/{id}`)
 *   - Incremental checkpoint/resume (no duplicate uploads on retry/restart)
 *   - 429 exponential backoff + jitter
 *   - Clean AssetManifest.luau generation (no empty PENDING bloat)
 *
 * Usage (PowerShell):
 *   $env:ROBLOX_API_KEY="your-key"
 *   node assets/scripts/roblox/upload_assets.js --dry-run
 *   node assets/scripts/roblox/upload_assets.js --limit=1
 *   node assets/scripts/roblox/upload_assets.js
 *
 * Optional flags:
 *   --dry-run                Simulate without sending uploads
 *   --limit=<N>              Upload at most N pending files (great for testing 1 file first)
 *   --category=<name>        Filter by category or subcategory (e.g. foods, pets, environments)
 *   --meshes-only            Upload base meshes only (skip separate animation GLBs)
 *   --manifest=<path>        Custom manifest path (default: assets/exported/manifest.json)
 *   --fresh                  Ignore previous checkpoint in manifest_with_ids.json
 */

const fs = require('fs');
const path = require('path');
const { performance } = require('perf_hooks');

// ============================================================================
// CONFIGURATION
// ============================================================================

const CONFIG = {
  defaultManifestPath: 'assets/exported/manifest.json',
  fallbackManifestPath: 'assets/exported/manifest_full.json',
  exportedRoot: 'assets/exported',
  outputManifestPath: 'assets/exported/manifest_with_ids.json',
  assetManifestLuauPath: 'src/shared/AssetManifest.luau',

  // Open Cloud API
  apiBaseUrl: 'https://apis.roblox.com',
  introspectUrl: 'https://apis.roblox.com/api-keys/v1/introspect',
  uploadUrl: 'https://apis.roblox.com/assets/v1/assets',

  // Rate limiting (Open Cloud Assets limit: ~60-100 req/min)
  defaultConcurrency: 4,
  requestDelayMs: 650,
  pollIntervalMs: 1800,
  pollTimeoutMs: 90000,

  // Retry settings
  maxRetries: 4,
  retryBaseDelayMs: 1500,
};

// ============================================================================
// UTILITIES
// ============================================================================

function log(level, message, data = null) {
  const timestamp = new Date().toISOString();
  const prefix = `[${timestamp}] [${level.toUpperCase()}]`;
  if (data) {
    console.log(`${prefix} ${message}`, data);
  } else if (level !== 'debug') {
    console.log(`${prefix} ${message}`);
  }
}

function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

function sanitizeDisplayName(rawName) {
  const cleaned = String(rawName || 'DDTF_Asset')
    .replace(/[^a-zA-Z0-9 _-]/g, '_')
    .trim();
  return (cleaned || 'DDTF_Asset').slice(0, 50);
}

function isRealAssetId(id) {
  return typeof id === 'string' && /^\d+$/.test(id);
}

function getApiKey(dryRun = false) {
  const key = process.env.ROBLOX_API_KEY;
  if (!key && !dryRun) {
    throw new Error(
      'ROBLOX_API_KEY environment variable not set. Create one at https://create.roblox.com/credentials/api-keys with Assets Read/Write.'
    );
  }
  return key || 'dry-run-key';
}

// ============================================================================
// HTTP CLIENT (Open Cloud Assets API v1)
// ============================================================================

class RobloxApiClient {
  constructor(apiKey, creatorOverride = null) {
    this.apiKey = apiKey;
    this.creator = creatorOverride; // { userId: "..." } or { groupId: "..." }
    this.requestCount = 0;
    this.nextAllowedTime = 0;
  }

  async throttle() {
    const now = Date.now();
    const scheduled = Math.max(now, this.nextAllowedTime);
    this.nextAllowedTime = scheduled + CONFIG.requestDelayMs;
    const waitMs = scheduled - now;
    if (waitMs > 0) {
      await sleep(waitMs);
    }
    this.requestCount++;
  }

  async introspect() {
    const response = await fetch(CONFIG.introspectUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'User-Agent': 'DDTF-Asset-Uploader/2.0',
      },
      body: JSON.stringify({ apiKey: this.apiKey }),
    });

    const text = await response.text();
    let data = {};
    try {
      data = text ? JSON.parse(text) : {};
    } catch {
      throw new Error(`Introspect parse error (HTTP ${response.status}): ${text}`);
    }

    if (!response.ok) {
      throw new Error(`API key introspection failed (HTTP ${response.status}): ${JSON.stringify(data)}`);
    }
    if (!data.enabled || data.expired) {
      throw new Error(`API key "${data.name}" is disabled or expired.`);
    }

    const assetScope = (data.scopes || []).find(s => s.name === 'asset');
    const canWrite = assetScope && Array.isArray(assetScope.operations) && assetScope.operations.includes('write');
    if (!canWrite) {
      throw new Error(`API key "${data.name}" is missing the "asset:write" scope.`);
    }

    if (!this.creator) {
      if (process.env.ROBLOX_GROUP_ID) {
        this.creator = { groupId: String(process.env.ROBLOX_GROUP_ID) };
      } else if (process.env.ROBLOX_USER_ID) {
        this.creator = { userId: String(process.env.ROBLOX_USER_ID) };
      } else if (data.authorizedUserId) {
        this.creator = { userId: String(data.authorizedUserId) };
      } else {
        throw new Error('Could not determine creator userId/groupId. Set ROBLOX_USER_ID or ROBLOX_GROUP_ID.');
      }
    }

    return {
      keyName: data.name,
      authorizedUserId: data.authorizedUserId,
      creator: this.creator,
    };
  }

  getMimeType(filePath) {
    const ext = path.extname(filePath).toLowerCase();
    const types = {
      '.glb': 'model/gltf-binary',
      '.gltf': 'model/gltf+json',
      '.fbx': 'model/fbx',
      '.png': 'image/png',
      '.jpg': 'image/jpeg',
      '.jpeg': 'image/jpeg',
      '.webp': 'image/webp',
    };
    return types[ext] || 'application/octet-stream';
  }

  async uploadFile(filePath, assetType, name, description = '') {
    if (!this.creator) {
      throw new Error('Creator context not initialized. Call introspect() first.');
    }

    const fileBuffer = fs.readFileSync(filePath);
    const mimeType = this.getMimeType(filePath);

    const requestPayload = {
      assetType,
      displayName: sanitizeDisplayName(name),
      description: String(description || 'DDTF Game Asset').slice(0, 1000),
      creationContext: {
        creator: this.creator,
      },
    };

    const form = new FormData();
    form.append('request', JSON.stringify(requestPayload));
    form.append('fileContent', new Blob([fileBuffer], { type: mimeType }), path.basename(filePath));

    await this.throttle();

    const response = await fetch(CONFIG.uploadUrl, {
      method: 'POST',
      headers: {
        'x-api-key': this.apiKey,
        'User-Agent': 'DDTF-Asset-Uploader/2.0',
      },
      body: form,
    });

    const responseText = await response.text();
    let parsed = {};
    try {
      parsed = responseText ? JSON.parse(responseText) : {};
    } catch {
      parsed = { raw: responseText };
    }

    if (!response.ok) {
      const err = new Error(`HTTP ${response.status}: ${JSON.stringify(parsed)}`);
      err.status = response.status;
      err.retryAfter = response.headers.get('retry-after');
      throw err;
    }

    // Immediate completion (rare) or long-running operation polling (standard)
    if (parsed.done && parsed.response && parsed.response.assetId) {
      return {
        assetId: String(parsed.response.assetId),
        operationPath: parsed.path || parsed.operationId || null,
      };
    }

    const opPath = parsed.path || (parsed.operationId ? `operations/${parsed.operationId}` : null);
    if (!opPath) {
      throw new Error(`Unexpected upload response (no operation path): ${JSON.stringify(parsed)}`);
    }

    return this.pollOperation(opPath);
  }

  async pollOperation(opPath) {
    const cleanPath = opPath.startsWith('assets/v1/') ? opPath : `assets/v1/${opPath.replace(/^\/+/, '')}`;
    const pollUrl = `${CONFIG.apiBaseUrl}/${cleanPath}`;
    const deadline = Date.now() + CONFIG.pollTimeoutMs;

    while (Date.now() < deadline) {
      await sleep(CONFIG.pollIntervalMs);
      await this.throttle();

      const response = await fetch(pollUrl, {
        method: 'GET',
        headers: {
          'x-api-key': this.apiKey,
          'User-Agent': 'DDTF-Asset-Uploader/2.0',
        },
      });

      const text = await response.text();
      let op = {};
      try {
        op = text ? JSON.parse(text) : {};
      } catch {
        op = { raw: text };
      }

      if (response.status === 429 || response.status >= 500) {
        log('warn', `  -> Poll transient HTTP ${response.status}, retrying...`);
        continue;
      }

      if (!response.ok) {
        const err = new Error(`Operation poll HTTP ${response.status}: ${JSON.stringify(op)}`);
        err.status = response.status;
        throw err;
      }

      if (op.done) {
        if (op.error) {
          const err = new Error(`Asset processing rejected by Roblox: ${JSON.stringify(op.error)}`);
          err.status = 400; // non-retryable moderation/format error
          throw err;
        }
        const assetId = op.response && (op.response.assetId || op.response.id);
        if (!assetId) {
          throw new Error(`Operation completed without assetId: ${JSON.stringify(op)}`);
        }
        return {
          assetId: String(assetId),
          operationPath: opPath,
        };
      }
    }

    throw new Error(`Timed out waiting for operation ${opPath} after ${CONFIG.pollTimeoutMs / 1000}s`);
  }
}

// ============================================================================
// ASSET PROCESSOR
// ============================================================================

class AssetUploader {
  constructor(client, manifest, options = {}) {
    this.client = client;
    this.manifest = manifest;
    this.dryRun = Boolean(options.dryRun);
    this.limit = options.limit || Infinity;
    this.concurrency = Math.max(1, options.concurrency || CONFIG.defaultConcurrency);
    this.meshesOnly = Boolean(options.meshesOnly);
    this.fresh = Boolean(options.fresh);
    this.fileIndex = this.indexExportedFiles(CONFIG.exportedRoot);

    this.results = {
      uploaded: {},
      failed: {},
      stats: { total: 0, success: 0, resumed: 0, failed: 0, skipped: 0 },
    };

    if (!this.fresh && !this.dryRun) {
      this.loadCheckpoint();
    }
  }

  indexExportedFiles(rootDir) {
    const map = new Map();
    function walk(dir) {
      if (!fs.existsSync(dir)) return;
      for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory()) {
          walk(full);
        } else if (entry.name.toLowerCase().endsWith('.glb')) {
          map.set(entry.name, full);
        }
      }
    }
    walk(rootDir);
    return map;
  }

  loadCheckpoint() {
    if (!fs.existsSync(CONFIG.outputManifestPath)) return;
    try {
      const prev = JSON.parse(fs.readFileSync(CONFIG.outputManifestPath, 'utf8'));
      const prevUploaded = prev.uploadedAssets || {};
      let restored = 0;
      for (const [meshFile, info] of Object.entries(prevUploaded)) {
        if (info && isRealAssetId(String(info.assetId))) {
          this.results.uploaded[meshFile] = info;
          restored++;
        }
      }
      if (restored > 0) {
        log('info', `Loaded checkpoint: ${restored} already-uploaded assets will be skipped.`);
      }
    } catch (e) {
      log('warn', `Could not read previous checkpoint: ${e.message}`);
    }
  }

  collectMeshFiles() {
    const files = new Set();
    for (const asset of Object.values(this.manifest.assets || {})) {
      if (asset.mesh_file) {
        files.add(asset.mesh_file);
      }
      if (!this.meshesOnly && asset.animations) {
        for (const animFile of Object.values(asset.animations)) {
          files.add(animFile);
        }
      }
    }
    return Array.from(files).sort();
  }

  async uploadAll() {
    log(
      'info',
      `Starting asset upload (dryRun: ${this.dryRun}, meshesOnly: ${this.meshesOnly}, concurrency: ${this.concurrency}, limit: ${this.limit})`
    );
    const startTime = performance.now();

    const meshFiles = this.collectMeshFiles();
    log('info', `Manifest references ${meshFiles.length} unique GLB files (indexed ${this.fileIndex.size} GLBs on disk)`);

    const pending = [];
    for (const meshFile of meshFiles) {
      if (this.results.uploaded[meshFile] && isRealAssetId(String(this.results.uploaded[meshFile].assetId))) {
        this.results.stats.resumed++;
        this.results.stats.total++;
        continue;
      }
      if (pending.length < this.limit) {
        pending.push(meshFile);
      }
    }

    if (pending.length === 0) {
      log('info', 'All manifest files are already uploaded!');
    } else {
      let cursor = 0;
      const workerCount = this.dryRun ? 1 : Math.min(this.concurrency, pending.length);
      const workers = Array.from({ length: workerCount }, async () => {
        while (cursor < pending.length) {
          const idx = cursor++;
          const meshFile = pending[idx];
          await this.uploadMesh(meshFile);
          this.results.stats.total++;
          if (!this.dryRun) {
            this.saveUpdatedManifest(false);
          }
        }
      });
      await Promise.all(workers);
    }

    if (!this.dryRun) {
      this.saveUpdatedManifest(true);
      this.generateAssetManifestLuau();
    } else {
      log('info', '[DRY RUN] Skipped overwriting manifest_with_ids.json and AssetManifest.luau.');
    }

    const elapsed = ((performance.now() - startTime) / 1000).toFixed(1);
    log('info', `Upload finished in ${elapsed}s`, this.results.stats);

    return this.results;
  }

  async uploadMesh(meshFile) {
    const filePath = this.fileIndex.get(meshFile) || path.join(CONFIG.exportedRoot, meshFile);
    if (!fs.existsSync(filePath)) {
      log('warn', `File not found on disk: ${meshFile}`);
      this.results.stats.skipped++;
      return;
    }

    const stats = fs.statSync(filePath);
    const sizeKB = (stats.size / 1024).toFixed(1);
    const assetName = path.basename(meshFile, '.glb');

    log('info', `Uploading ${meshFile} (${sizeKB} KB)...`);

    if (this.dryRun) {
      this.results.uploaded[meshFile] = {
        assetId: `dryrun_${assetName}`,
        name: assetName,
        file: meshFile,
        sizeBytes: stats.size,
      };
      this.results.stats.success++;
      return;
    }

    let lastError = 'Unknown error';
    for (let attempt = 1; attempt <= CONFIG.maxRetries; attempt++) {
      try {
        const result = await this.client.uploadFile(
          filePath,
          'Model',
          assetName,
          `DDTF Game Asset - ${assetName}`
        );

        log('info', `  -> Success: rbxassetid://${result.assetId}`);
        this.results.uploaded[meshFile] = {
          assetId: result.assetId,
          name: assetName,
          file: meshFile,
          sizeBytes: stats.size,
          operationPath: result.operationPath,
        };
        this.results.stats.success++;
        return;
      } catch (error) {
        lastError = error.message;
        log('warn', `  -> Attempt ${attempt}/${CONFIG.maxRetries} failed: ${error.message}`);

        // Do not retry non-transient 4xx errors (except 429)
        if (error.status && error.status >= 400 && error.status < 500 && error.status !== 429) {
          break;
        }

        if (attempt < CONFIG.maxRetries) {
          const retryAfterMs = error.retryAfter ? Number(error.retryAfter) * 1000 : 0;
          const backoffMs = CONFIG.retryBaseDelayMs * Math.pow(2, attempt - 1) + Math.floor(Math.random() * 500);
          await sleep(Math.max(retryAfterMs, backoffMs));
        }
      }
    }

    log('error', `  -> FAILED: ${meshFile} (${lastError})`);
    this.results.failed[meshFile] = { file: meshFile, error: lastError };
    this.results.stats.failed++;
  }

  saveUpdatedManifest(verbose = true) {
    const updatedAssets = {};
    for (const [assetId, asset] of Object.entries(this.manifest.assets || {})) {
      const clone = { ...asset };
      if (asset.mesh_file && this.results.uploaded[asset.mesh_file]) {
        clone.robloxAssetId = this.results.uploaded[asset.mesh_file].assetId;
      }
      if (asset.animations) {
        clone.animationAssetIds = {};
        for (const [animName, animFile] of Object.entries(asset.animations)) {
          if (this.results.uploaded[animFile]) {
            clone.animationAssetIds[animName] = this.results.uploaded[animFile].assetId;
          }
        }
      }
      updatedAssets[assetId] = clone;
    }

    const updatedManifest = {
      version: this.manifest.version || '1.0',
      uploadDate: new Date().toISOString(),
      uploadStats: this.results.stats,
      uploadedAssets: this.results.uploaded,
      failedAssets: this.results.failed,
      assets: updatedAssets,
    };

    fs.writeFileSync(CONFIG.outputManifestPath, JSON.stringify(updatedManifest, null, 2));
    if (verbose) {
      log('info', `Updated manifest saved to ${CONFIG.outputManifestPath}`);
    }
  }

  generateAssetManifestLuau() {
    log('info', 'Generating compact AssetManifest.luau...');

    const lines = [
      '--!strict',
      '-- Auto-generated Asset Manifest with Roblox AssetIds',
      `-- Generated: ${new Date().toISOString()}`,
      `-- Source: ${CONFIG.outputManifestPath}`,
      '',
      'local AssetManifest = {}',
      '',
      'AssetManifest.Assets = {',
    ];

    for (const [assetId, asset] of Object.entries(this.manifest.assets || {})) {
      const robloxAssetId = this.results.uploaded[asset.mesh_file]?.assetId || 'PENDING';
      const animIds = {};
      if (asset.animations) {
        for (const [animName, animFile] of Object.entries(asset.animations)) {
          animIds[animName] = this.results.uploaded[animFile]?.assetId || 'PENDING';
        }
      }

      lines.push(`\t["${assetId}"] = {`);
      lines.push(`\t\tname = "${asset.name || assetId}",`);
      lines.push(`\t\tcategory = "${asset.category || 'unknown'}",`);
      lines.push(`\t\tsubcategory = "${asset.subcategory || 'default'}",`);
      lines.push(`\t\trarity = "${asset.rarity || 'common'}",`);
      lines.push(`\t\tmeshFile = "${asset.mesh_file || ''}",`);
      lines.push(`\t\trobloxAssetId = "${robloxAssetId}",`);

      if (Object.keys(animIds).length > 0) {
        lines.push('\t\tanimationAssetIds = {');
        for (const [animName, animAssetId] of Object.entries(animIds)) {
          lines.push(`\t\t\t["${animName}"] = "${animAssetId}",`);
        }
        lines.push('\t\t},');
      }

      if (Array.isArray(asset.stack_points) && asset.stack_points.length > 0) {
        lines.push('\t\tstackPoints = {');
        for (const sp of asset.stack_points) {
          lines.push(
            `\t\t\t{ name = "${sp.name}", position = Vector3.new(${sp.position.join(', ')}), rotation = Vector3.new(${sp.rotation.join(', ')}), scale = Vector3.new(${sp.scale.join(', ')}) },`
          );
        }
        lines.push('\t\t},');
      }
      lines.push('\t},');
    }

    lines.push('}');
    lines.push('');
    // Empty table kept for API compatibility (textures are embedded inside GLB models)
    lines.push('AssetManifest.SurfaceAppearances = {}');
    lines.push('');
    lines.push('function AssetManifest.GetAssetId(assetId: string): string');
    lines.push('\tlocal asset = AssetManifest.Assets[assetId]');
    lines.push('\treturn if asset then asset.robloxAssetId else ""');
    lines.push('end');
    lines.push('');
    lines.push('function AssetManifest.GetAnimationAssetId(assetId: string, animationName: string): string');
    lines.push('\tlocal asset = AssetManifest.Assets[assetId]');
    lines.push('\treturn if asset and asset.animationAssetIds and asset.animationAssetIds[animationName] then asset.animationAssetIds[animationName] else ""');
    lines.push('end');
    lines.push('');
    lines.push('function AssetManifest.GetSurfaceAppearance(name: string): { colorMap: string, metalnessMap: string, roughnessMap: string, normalMap: string }?');
    lines.push('\treturn (AssetManifest.SurfaceAppearances :: any)[name]');
    lines.push('end');
    lines.push('');
    lines.push('return AssetManifest');
    lines.push('');

    fs.writeFileSync(CONFIG.assetManifestLuauPath, lines.join('\n'));
    log('info', `AssetManifest.luau updated (${lines.length} lines) at ${CONFIG.assetManifestLuauPath}`);
  }
}

// ============================================================================
// MAIN
// ============================================================================

async function main() {
  const args = process.argv.slice(2);
  const dryRun = args.includes('--dry-run');
  const meshesOnly = args.includes('--meshes-only');
  const fresh = args.includes('--fresh');
  const categoryFilter = args.find(a => a.startsWith('--category='))?.split('=')[1];
  const limitArg = args.find(a => a.startsWith('--limit='))?.split('=')[1];
  const limit = limitArg ? Math.max(1, parseInt(limitArg, 10)) : Infinity;
  const concArg = args.find(a => a.startsWith('--concurrency='))?.split('=')[1];
  const concurrency = concArg ? Math.max(1, parseInt(concArg, 10)) : CONFIG.defaultConcurrency;
  const manifestArg = args.find(a => a.startsWith('--manifest='))?.split('=')[1];

  const manifestPath =
    manifestArg || (fs.existsSync(CONFIG.defaultManifestPath) ? CONFIG.defaultManifestPath : CONFIG.fallbackManifestPath);

  try {
    log('info', `Loading manifest from ${manifestPath}...`);
    const manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8'));

    if (categoryFilter) {
      const filtered = {};
      for (const [k, v] of Object.entries(manifest.assets || {})) {
        if (v.category === categoryFilter || v.subcategory === categoryFilter) {
          filtered[k] = v;
        }
      }
      manifest.assets = filtered;
      log('info', `Filtered to category "${categoryFilter}": ${Object.keys(filtered).length} assets`);
    }

    const apiKey = getApiKey(dryRun);
    const client = new RobloxApiClient(apiKey);

    if (!dryRun) {
      const info = await client.introspect();
      log('info', `Authenticated key "${info.keyName}" -> creator ${JSON.stringify(info.creator)}`);
    }

    const uploader = new AssetUploader(client, manifest, { dryRun, limit, concurrency, meshesOnly, fresh });
    await uploader.uploadAll();

    console.log('\n========== UPLOAD SUMMARY ==========');
    console.log(`Total:   ${uploader.results.stats.total}`);
    console.log(`Success: ${uploader.results.stats.success}`);
    console.log(`Resumed: ${uploader.results.stats.resumed}`);
    console.log(`Failed:  ${uploader.results.stats.failed}`);
    console.log(`Skipped: ${uploader.results.stats.skipped}`);
    console.log(`API Req: ${client.requestCount}`);

    if (Object.keys(uploader.results.failed).length > 0) {
      console.log('\nFailed uploads:');
      for (const [file, info] of Object.entries(uploader.results.failed)) {
        console.log(`  - ${file}: ${info.error}`);
      }
      process.exit(1);
    }
  } catch (error) {
    log('error', `Fatal error: ${error.message}`);
    process.exit(1);
  }
}

main();

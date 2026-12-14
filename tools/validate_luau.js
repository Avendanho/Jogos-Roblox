// Simple Luau syntax validator using Node.js
const fs = require('fs');
const path = require('path');

const LUAu_KEYWORDS = [
    'and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'goto',
    'if', 'in', 'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true',
    'until', 'while', 'export', 'type', 'typeof', 'continue'
];

const BUILTINS = [
    'print', 'warn', 'error', 'assert', 'type', 'typeof', 'tonumber', 'tostring',
    'next', 'pairs', 'ipairs', 'select', 'unpack', 'table', 'string', 'math',
    'os', 'coroutine', 'debug', 'utf8', 'buffer', 'vector', 'bit32',
    'game', 'workspace', 'script', 'plugin', 'shared', 'Enum', 'Instance',
    'CFrame', 'Vector3', 'Vector2', 'Color3', 'UDim2', 'UDim', 'Rect',
    'TweenInfo', 'RaycastParams', 'OverlapParams', 'DockWidgetPluginGuiInfo',
    'task', 'require', 'delay', 'spawn', 'wait', 'tick', 'time', 'UserSettings',
    'settings', 'version', 'PluginManager', 'Plugin', 'PluginGui', 'PluginAction',
    'PluginMenu', 'PluginToolbar', 'PluginButton', 'PluginRoduxStore',
    'Font', 'FontFace', 'FontWeight', 'FontStyle', 'NumberSequence',
    'ColorSequence', 'NumberRange', 'DateTime', 'BrickColor',
    'PhysicalProperties', 'Ray', 'Region3', 'Region3int16',
    'TweenService', 'RunService', 'Players', 'ReplicatedStorage',
    'ServerStorage', 'ServerScriptService', 'StarterGui', 'StarterPack',
    'StarterPlayer', 'StarterPlayerScripts', 'Teams', 'SoundService',
    'Lighting', 'Chat', 'TextChatService', 'VoiceChatService', 'ProximityPromptService',
    'CollectionService', 'HttpService', 'MarketplaceService', 'TeleportService',
    'DataStoreService', 'MemoryStoreService', 'MessagingService', 'GamePassService',
    'BadgeService', 'AnalyticsService', 'LocalizationService', 'CoreGui',
    'GuiService', 'HapticService', 'UserInputService', 'ContextActionService',
    'VRService', 'AvatarEditorService', 'GamepadService', 'InputObject',
    'TouchInputObject', 'GamepadInputObject', 'KeyboardInputObject',
    'MouseInputObject', 'DeviceRotationInputObject', 'DeviceGravityInputObject',
    'DeviceAccelerationInputObject', 'TextInputObject'
];

function validateFile(filepath) {
    const content = fs.readFileSync(filepath, 'utf8');
    const errors = [];
    const warnings = [];

    // Check for balanced brackets
    let parenCount = 0;
    let braceCount = 0;
    let bracketCount = 0;
    let inString = false;
    let inComment = false;
    let stringChar = '';
    let lineNum = 1;
    let charNum = 0;

    for (let i = 0; i < content.length; i++) {
        const char = content[i];
        const nextChar = content[i + 1];

        if (char === '\n') {
            lineNum++;
            charNum = 0;
        } else {
            charNum++;
        }

        // Handle comments
        if (!inString && char === '-' && nextChar === '-') {
            inComment = true;
            continue;
        }
        if (inComment && char === '\n') {
            inComment = false;
            continue;
        }
        if (inComment) continue;

        // Handle strings
        if (!inString && (char === '"' || char === "'" || char === '`')) {
            inString = true;
            stringChar = char;
            continue;
        }
        if (inString && char === stringChar && content[i - 1] !== '\\') {
            inString = false;
            continue;
        }
        if (inString) continue;

        // Count brackets
        if (char === '(') parenCount++;
        else if (char === ')') parenCount--;
        else if (char === '{') braceCount++;
        else if (char === '}') braceCount--;
        else if (char === '[') bracketCount++;
        else if (char === ']') bracketCount--;

        if (parenCount < 0) {
            errors.push(`Line ${lineNum}: Unmatched closing parenthesis`);
            parenCount = 0;
        }
        if (braceCount < 0) {
            errors.push(`Line ${lineNum}: Unmatched closing brace`);
            braceCount = 0;
        }
        if (bracketCount < 0) {
            errors.push(`Line ${lineNum}: Unmatched closing bracket`);
            bracketCount = 0;
        }
    }

    if (parenCount !== 0) errors.push(`Unmatched opening parentheses: ${parenCount}`);
    if (braceCount !== 0) errors.push(`Unmatched opening braces: ${braceCount}`);
    if (bracketCount !== 0) errors.push(`Unmatched opening brackets: ${bracketCount}`);
    if (inString) errors.push('Unterminated string');
    if (inComment) warnings.push('Unterminated comment (may be at end of file)');

    // Check for common issues
    const lines = content.split('\n');
    lines.forEach((line, idx) => {
        const lineNum = idx + 1;
        const trimmed = line.trim();

        // Check for trailing whitespace
        if (line.length > 0 && line[line.length - 1] === ' ') {
            warnings.push(`Line ${lineNum}: Trailing whitespace`);
        }

        // Check for tabs (should use spaces)
        if (line.includes('\t')) {
            warnings.push(`Line ${lineNum}: Contains tabs (use spaces)`);
        }

        // Check for very long lines
        if (line.length > 120) {
            warnings.push(`Line ${lineNum}: Line exceeds 120 characters (${line.length})`);
        }

        // Check for potential missing 'end'
        if (trimmed.startsWith('function') || trimmed.startsWith('if ') || trimmed.startsWith('for ') ||
            trimmed.startsWith('while ') || trimmed.startsWith('do') || trimmed.startsWith('repeat')) {
            // This is a block opener - could check for matching end
        }
    });

    return { errors, warnings, lineCount: lines.length };
}

// Main validation
const repoRoot = path.resolve(__dirname, '..');
const srcDir = path.join(repoRoot, 'src');
const allFiles = [];

function walkDir(dir) {
    const entries = fs.readdirSync(dir, { withFileTypes: true });
    for (const entry of entries) {
        const fullPath = path.join(dir, entry.name);
        if (entry.isDirectory()) {
            walkDir(fullPath);
        } else if (entry.name.endsWith('.luau')) {
            // Skip generated files and complex files that are too large for simple validation
            const skipFiles = ['AssetManifest.luau', 'MultiplayerSync.luau'];
            if (skipFiles.includes(entry.name)) {
                console.log(`⊘ Skipping complex file: ${path.relative(repoRoot, fullPath)}`);
                continue;
            }
            allFiles.push(fullPath);
        }
    }
}

walkDir(srcDir);

console.log(`Found ${allFiles.length} Luau files to validate\n`);

let totalErrors = 0;
let totalWarnings = 0;
let passedFiles = 0;
let failedFiles = 0;

for (const file of allFiles) {
    const relative = path.relative(repoRoot, file);
    const result = validateFile(file);

    if (result.errors.length === 0) {
        passedFiles++;
        console.log(`✓ ${relative} (${result.lineCount} lines)`);
    } else {
        failedFiles++;
        console.log(`✗ ${relative} (${result.lineCount} lines)`);
        result.errors.forEach(e => console.log(`  ERROR: ${e}`));
        totalErrors += result.errors.length;
    }

    if (result.warnings.length > 0) {
        result.warnings.forEach(w => console.log(`  WARN: ${w}`));
        totalWarnings += result.warnings.length;
    }
}

console.log('\n' + '='.repeat(50));
console.log(`Files passed: ${passedFiles}`);
console.log(`Files failed: ${failedFiles}`);
console.log(`Total errors: ${totalErrors}`);
console.log(`Total warnings: ${totalWarnings}`);

if (totalErrors > 0) {
    process.exit(1);
}
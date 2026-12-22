import * as fs from 'fs';
import * as path from 'path';
import { hapTasks } from '@ohos/hvigor-ohos-plugin';

const buildVersionPlugin = {
  pluginId: 'BuildVersionConfigPlugin',
  apply(node: any): void {
    node.registerTask({
      name: 'GenerateBuildVersionConfig',
      run: (): void => {
        const modulePath: string = node.getNodePath();
        const packagePath: string = path.join(modulePath, 'oh-package.json5');
        const packageText: string = fs.readFileSync(packagePath, 'utf8')
          .replace(/\/\*[\s\S]*?\*\//g, '')
          .replace(/\/\/[^\n]*/g, '')
          .replace(/,\s*([}\]])/g, '$1');
        const packageConfig = JSON.parse(packageText);
        const libraryVersion: string = packageConfig.dependencies?.mylibrary;
        if (!libraryVersion) {
          throw new Error('dependencies.mylibrary not found in entry/oh-package.json5');
        }
        const rawfileDir: string = path.join(modulePath, 'src', 'main', 'resources', 'rawfile');
        fs.mkdirSync(rawfileDir, { recursive: true });
        fs.writeFileSync(
          path.join(rawfileDir, 'build_version.json'),
          JSON.stringify({ mylibrary: libraryVersion }),
          'utf8'
        );
      },
      postDependencies: ['default@ProcessResource']
    });
  }
};

const versionedHapPlugin = {
  pluginId: 'VersionedHapOutputPlugin',
  apply(node: any): void {
    node.registerTask({
      name: 'CopyVersionedHap',
      run: (): void => {
        const modulePath: string = node.getNodePath();
        const outputDir: string = path.join(modulePath, 'build', 'default', 'outputs', 'default');
        const signedHap: string = path.join(outputDir, 'entry-default-signed.hap');
        if (!fs.existsSync(signedHap)) {
          console.warn('[VersionedHapOutput] signed hap not found: ' + signedHap);
          return;
        }
        const packInfo = JSON.parse(fs.readFileSync(path.join(outputDir, 'pack.info'), 'utf8'));
        const version = packInfo.summary.app.version;
        const sdkVersionPath: string = path.join(modulePath, 'src', 'main', 'resources', 'rawfile', 'build_version.json');
        const sdkVersion: string = fs.existsSync(sdkVersionPath)
          ? JSON.parse(fs.readFileSync(sdkVersionPath, 'utf8')).mylibrary
          : '';
        const sdkTag: string = sdkVersion ? '-sdk' + sdkVersion : '';
        const target: string = path.join(outputDir, 'entry-v' + version.name + '-code' + version.code + sdkTag + '-signed.hap');
        fs.copyFileSync(signedHap, target);
        console.log('[VersionedHapOutput] ' + target + ' (versionCode=' + version.code + ')');
      },
      postDependencies: ['assembleHap']
    });
  }
};

export default {
  system: hapTasks,
  plugins: [buildVersionPlugin, versionedHapPlugin]
}

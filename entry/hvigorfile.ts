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

export default {
  system: hapTasks,
  plugins: [buildVersionPlugin]
}

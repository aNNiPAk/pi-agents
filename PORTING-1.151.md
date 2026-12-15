# VS Code Insiders 1.151

The patch targets commit `29995c8b2db54a35ddb7b6c1fef20e4238828481`, reported by the installed `code-insiders.cmd --version`.

The previous Pi patch was applied to the new source revision. The Agent Host registration conflict was resolved while retaining the new Copilot registration signature. The remaining Pi files were merged by Git.

The consolidated patch passed `git apply --cached --check` against a clean index of the target revision. TypeScript syntactic and semantic diagnostics reported zero errors for the 12 affected TypeScript files.

The complete client build did not finish in the temporary environment. The build process was stopped after it stalled while loading build dependencies. The graphical interface and Pi RPC were not tested on 1.151. The earlier reports and screenshots describe the previous revision.

The installed Insiders executable was left untouched. Prepare and build a separate source checkout using the script and instructions in the README.

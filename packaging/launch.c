// Finder launcher: open an OpenFOAM session in Terminal. Compiled, since osacompile ties the app to the build machine's macOS version.
#include <libgen.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char *argv[])
{
    char self[PATH_MAX], session[PATH_MAX];
    if (!realpath(argv[0], self)) { perror(argv[0]); return 1; }
    if (snprintf(session, sizeof session, "%s/../Resources/openfoam", dirname(self)) >= (int)sizeof session) return 1;
    execl("/usr/bin/open", "open", "-a", "Terminal", session, (char *)NULL);
    perror("open");
    return 1;
}

const { fixture } = require('./test/helpers')

fixture('cmake', (t, f) => {
  t.is(f.read('dep', 'share/greeting.txt'), 'hello', 'passes ARGS and FEATURES to the port')
})

fixture('overlay', async (t, f) => {
  t.is(
    f.read('dep', 'share/greeting.txt'),
    'hello',
    'builds the source with the overlaid CMakeLists.txt'
  )

  const configured = f.ran('dep', 'configure')

  await f.rebuild()

  t.is(
    f.ran('dep', 'configure'),
    configured,
    'does not configure the port again when nothing changed'
  )

  f.touch('cmake/ports/dep/CMakeLists.txt')

  await f.rebuild()

  t.ok(
    f.ran('dep', 'configure') > configured,
    'configures the port again when an overlay file changes'
  )
})

fixture('wraps', async (t, f) => {
  t.ok(f.exists('dep', 'share/dep.wrap'), 'copies the wrap into the subprojects of the source')

  const configured = f.ran('dep', 'configure')

  await f.rebuild()

  t.is(
    f.ran('dep', 'configure'),
    configured,
    'does not configure the port again when nothing changed'
  )
})

fixture('immediate', { build: false }, async (t, f) => {
  t.is(f.readBuild('configured.txt'), 'hello', 'builds the port while the project is configured')

  const configured = f.ran('dep', 'configure')

  await f.regenerate()

  t.is(
    f.ran('dep', 'configure'),
    configured,
    'does not configure the port again when nothing changed'
  )
})

fixture('host', { build: false }, (t, f) => {
  t.is(f.readBuild('dep_host-build.txt'), 'host', 'builds a HOST port for the host')
  t.is(f.readBuild('dep_host-toolchain.txt'), 'host', 'uses the toolchain of the host')
  t.is(f.readBuild('dep-build.txt'), 'target', 'builds the same project for the target alongside')
  t.is(f.readBuild('dep-list.txt'), '3', 'passes an argument that holds a list as one')
})

fixture(
  'deployment-target',
  {
    skip: process.platform !== 'darwin',
    define: ['CMAKE_OSX_DEPLOYMENT_TARGET=14.4']
  },
  (t, f) => {
    t.is(f.read('dep', 'share/target.txt'), '14.4', 'passes the deployment target to a port')
    t.is(
      f.read('dep-immediate', 'share/target.txt'),
      '14.4',
      'passes the deployment target to an IMMEDIATE port'
    )
  }
)

// Every offline specifier leaves out submodules, so this fixture declares ports
// that can't be fetched and is only configured. What the ports would clone is
// read from the clone scripts ExternalProject generates for them.
fixture('submodules', { build: false }, (t, f) => {
  t.absent(
    f.cloneScript('with-submodules').includes('submodule.active=none'),
    'clones submodules by default'
  )
  t.ok(
    f.cloneScript('without-submodules').includes('submodule.active=none'),
    'skips submodules with SUBMODULES OFF'
  )
})

// Running an Autotools port on Windows needs MSYS2 at C:/tools/msys64, which
// the runners don't have.
fixture('autotools', { skip: process.platform === 'win32' }, (t, f) => {
  t.is(
    f.read('dep', 'share/greeting.txt'),
    'hello',
    'runs ENTRYPOINT with ARGS and installs into the prefix'
  )
})

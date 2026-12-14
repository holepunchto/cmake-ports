const test = require('brittle')
const fs = require('fs')
const path = require('path')
const make = require('bare-make')

const root = path.resolve(__dirname, '..')
const modules = path.join(root, 'node_modules')

// Builds a fixture from scratch and hands it to `fn` to check what its ports
// produced.
exports.fixture = function fixture(name, opts, fn) {
  if (typeof opts === 'function') {
    fn = opts
    opts = {}
  }

  const { build = true, define = [], ...testOpts } = opts

  test(name, { timeout: 300000, ...testOpts }, async (t) => {
    const cwd = path.join(__dirname, 'fixtures', name)

    // A port keeps its own CMake cache, which a fresh configure of the fixture
    // leaves alone, so start from an empty build directory instead.
    fs.rmSync(path.join(cwd, 'build'), { recursive: true, force: true })

    await generate(cwd, define)

    if (build) await make.build({ cwd, build: 'build', stdio: 'inherit' })

    await fn(t, new Fixture(cwd))
  })
}

function generate(cwd, define = []) {
  return make.generate({
    cwd,
    source: '.',
    build: 'build',
    define: [`cmake-ports_DIR=${root}`, `CMAKE_PREFIX_PATH=${modules}`, ...define],
    stdio: 'inherit'
  })
}

class Fixture {
  constructor(cwd) {
    this.cwd = cwd
  }

  regenerate() {
    return generate(this.cwd)
  }

  rebuild() {
    return make.build({ cwd: this.cwd, build: 'build', stdio: 'inherit' })
  }

  readBuild(file) {
    return fs.readFileSync(path.join(this.cwd, 'build', file), 'utf8')
  }

  // The fixtures fetch every port they build from a Git bundle named after the
  // port, and declare every other port as `github:example/<port>`.
  prefix(port) {
    return path.join(this.cwd, 'build', '_ports', `git+bundle+${port}`)
  }

  cloneScript(port) {
    const target = `github+example+${port}`

    return fs.readFileSync(
      path.join(this.cwd, 'build', '_ports', target, 'tmp', `${target}-gitclone.cmake`),
      'utf8'
    )
  }

  read(port, file) {
    return fs.readFileSync(path.join(this.prefix(port), file), 'utf8')
  }

  exists(port, file) {
    return fs.existsSync(path.join(this.prefix(port), file))
  }

  // When the given step of a port last ran, from the stamp ExternalProject
  // leaves behind in the port's `<result>_STAMP_DIR`.
  ran(port, step) {
    const target = `git+bundle+${port}`

    return fs.statSync(path.join(this.prefix(port), 'src', `${target}-stamp`, `${target}-${step}`))
      .mtimeMs
  }

  touch(file) {
    const now = new Date()

    fs.utimesSync(path.join(this.cwd, file), now, now)
  }
}

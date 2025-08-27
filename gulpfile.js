var gulp        = require('gulp'),
    // this is an arbitrary object that loads all gulp plugins in package.json.
    $           = require("gulp-load-plugins")(),
    path        = require('path'),
    browserSync = require('browser-sync'),
    reload      = browserSync.reload,
    uglify      = require('gulp-uglify');

var requireDir = require('require-dir');
    requireDir('./gulp_tasks');

gulp.task('browser-sync', function() {
  browserSync({
    server: {
      baseDir: "./dist",
    },
    logSnippet: false,
    open: false
  });
});

gulp.task('web', ['web_coffee', 'browser-sync'], function () {
  gulp.watch('src/scripts/web/*/*.coffee',['web_coffee', reload]);
  gulp.watch('src/scripts/web/*.coffee',['web_coffee', reload]);
  gulp.watch('src/scripts/core/*/*.*', ['web_coffee', reload]);
  gulp.watch('src/scripts/core/*.*', ['web_coffee', reload]);
});

gulp.task('hybrid', ['hybrid_coffee', 'browser-sync'], function () {
  gulp.watch('src/scripts/hybrid/*.coffee',['hybrid_coffee', reload]);
  gulp.watch('src/scripts/*/*.coffee',['hybrid_coffee', reload]);
  gulp.watch('src/scripts/core/*/*.*', ['hybrid_coffee', reload]);
  gulp.watch('src/scripts/core/*.*', ['web_coffee', reload]);
});

gulp.task('default', ['web', 'hybrid'], function () {
  gulp.watch('src/scripts/hybrid/*.coffee',[['web', 'hybrid'], reload]);
  gulp.watch('src/scripts/web/*.coffee',[['web', 'hybrid'], reload]);
  gulp.watch('src/scripts/core/*/*.*', [['web', 'hybrid'], reload]);
  gulp.watch('src/scripts/core/*.*', ['web_coffee', reload]);
});

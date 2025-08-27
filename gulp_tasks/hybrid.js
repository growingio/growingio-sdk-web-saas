var gulp        = require('gulp'),
    $           = require("gulp-load-plugins")(),
    browserSync = require('browser-sync'),
    reload      = browserSync.reload,
    uglify      = require('gulp-uglify');

gulp.task('hybrid_coffee', function() {
  return gulp.src('src/scripts/hybrid/main.coffee', { read: false })
    .pipe($.plumber())
    .pipe($.browserify({
      debug: true,
      insertGlobals: false,
      transform: ['coffeeify'],
      extensions: ['.coffee']
    }))
    .pipe( $.rename('app.js') )
    .pipe( gulp.dest('dist/scripts') );
});

gulp.task('hybrid_build', function() {
  return gulp.src('src/scripts/hybrid/main.coffee', { read: false })
    .pipe($.plumber())
    .pipe($.browserify({
      debug: true,
      insertGlobals: false,
      transform: ['coffeeify'],
      extensions: ['.coffee']
    }))
    .pipe( $.rename('vds_hybrid.min.js') )
    .pipe(uglify())
    .pipe( gulp.dest('dist/scripts') );
});

gulp.task('hybrid_build_v2', function() {
  return gulp.src('src/scripts/hybrid/main.coffee', { read: false })
    .pipe($.plumber())
    .pipe($.browserify({
      debug: true,
      insertGlobals: false,
      transform: ['coffeeify'],
      extensions: ['.coffee']
    }))
    .pipe( $.rename('gio_hybrid.min.js') )
    .pipe(uglify())
    .pipe( gulp.dest('dist/scripts') );
});

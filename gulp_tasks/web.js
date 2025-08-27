var gulp        = require('gulp'),
    $           = require("gulp-load-plugins")(),
    browserSync = require('browser-sync'),
    reload      = browserSync.reload,
    uglify      = require('gulp-uglify');
var exec        = require('child_process').execSync;
var cfg_name = 'sdk-config.cfg';
var tag_source_file = 'src/scripts/core/base_launcher.coffee';
var gio_tag_name = '2.2.0';

var command = {
  'gio_tag': function(gio_tag_name_pa) {
    console.log('running git tag:' + gio_tag_name_pa );
    return `git tag ${gio_tag_name_pa}`
  },
  'push_tag': function() {
    console.log('pushing tag:');
    return `git push origin --tags`
  },
  'find_tag': function() {
    return `echo \`sed -n '/version:\\s*"/p' ${tag_source_file}\` | awk -F"\\"" '{print $2}'`;
  }
};

gulp.task('web_coffee', function() {
  return gulp.src('src/scripts/web/main.coffee', { read: false })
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

gulp.task('web_build', function() {
  return gulp.src('src/scripts/web/main.coffee', { read: false })
    .pipe($.plumber())
    .pipe($.browserify({
      debug: true,
      insertGlobals: false,
      transform: ['coffeeify'],
      extensions: ['.coffee']
    }))
    .pipe( $.rename('gio.js') )
    .pipe(uglify())
    .pipe( gulp.dest('dist/scripts') );
});



gulp.task('gio', function () {
  gio_tag_name = exec(command.find_tag());
  console.log('tag:' + gio_tag_name)
  exec(command.cp_config());
  exec(command.upload_gio());
  exec(command.rm_config());
  exec(command.gio_tag(gio_tag_name));
  exec(command.push_tag());
  console.log('正式版上传成功!');
});

gulp.task('gio_bug_fix', function () {
  gio_tag_name = exec(command.find_tag());
  console.log('tag:' + gio_tag_name)
  exec(command.cp_config());
  exec(command.upload_gio());
  exec(command.rm_config());
  console.log('正式版(bug_fix)上传成功!');
});

gulp.task('gio_gate', function () {
  gio_tag_name = exec(command.find_tag());
  console.log('tag:' + gio_tag_name)
  exec(command.cp_config());
  exec(command.upload_gio_gate());
  exec(command.rm_config());
  console.log('灰度版上传成功!');
});

gulp.task('gio_ci', function () {
  gio_tag_name = exec(command.find_tag());
  console.log('tag:' + gio_tag_name)
  exec(command.cp_config());
  exec(command.upload_gio_ci());
  exec(command.rm_config());
  console.log('ci版上传成功!');
});

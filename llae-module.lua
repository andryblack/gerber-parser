name = 'gerber-parser'

dependencies = {
	'llae',
}

cmodules = {
	'clipperlib'
}

function install()
	install_scripts_dir(dir .. '/scripts/gerber')
end


build_lib = {

	project = [[
		includedirs{
			<%= format_mod_file(project:get_module('llae'),'src')%>,
			'include'
		}
		files {
			<%= format_file(module.dir,'src','clipperlib.h')  %>,
			<%= format_file(module.dir,'src','clipperlib.cpp')  %>,
			<%= format_file(module.dir,'src','clipperlib','clipper.cpp')  %>,
			<%= format_file(module.dir,'src','clipperlib','clipper.h')  %>,
			<%= format_file(module.dir,'src','clipperlib','clipper_offset.cpp')  %>,
			<%= format_file(module.dir,'src','clipperlib','clipper_offset.h')  %>,
		}
	]]
}

bind_headers = {
	{
		filename = '${dir}/src/clipperlib.h',
	}
}

includedir = '${dir}/src'
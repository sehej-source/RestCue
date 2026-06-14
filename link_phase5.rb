require 'xcodeproj'

project_path = '/Users/sehej.ahuja/Developer/RestCue/RestCue.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.first

def add_file_correctly(project, target, group_path, file_name)
  group = project.main_group
  group_path.split('/').each do |subgroup|
    group = group.children.find { |c| c.display_name == subgroup || c.path == subgroup } || group.new_group(subgroup)
  end
  
  # Check if the file reference already exists
  existing = group.files.find { |f| f.path == file_name }
  if existing
    puts "#{file_name} already exists in #{group_path}"
    return
  end
  
  file_ref = group.new_file(file_name)
  target.source_build_phase.add_file_reference(file_ref)
  puts "Correctly added #{file_name} to #{group_path}"
end

add_file_correctly(project, target, 'RestCue/Views', 'DiscoverView.swift')
add_file_correctly(project, target, 'RestCue/Views', 'CentersMapView.swift')
add_file_correctly(project, target, 'RestCue/Views', 'ArticlesListView.swift')

project.save
puts "Project linked."

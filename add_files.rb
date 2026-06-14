require 'xcodeproj'

project_path = '/Users/sehej.ahuja/Developer/RestCue/RestCue.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.first

def add_file_to_project(project, target, group_path, file_path)
  group = project.main_group
  group_path.split('/').each do |subgroup|
    group = group.children.find { |c| c.display_name == subgroup || c.path == subgroup } || group.new_group(subgroup)
  end
  
  file_ref = group.new_reference(file_path)
  target.source_build_phase.add_file_reference(file_ref)
  puts "Added #{file_path} to #{group_path}"
end

add_file_to_project(project, target, 'RestCue/Views', 'RestCue/Views/BreathingToolView.swift')
add_file_to_project(project, target, 'RestCue/Views/Components', 'RestCue/Views/Components/ResourceCard.swift')
add_file_to_project(project, target, 'RestCue/Views/Components', 'RestCue/Views/Components/CaregiverArticleView.swift')

project.save
puts "Saved project."

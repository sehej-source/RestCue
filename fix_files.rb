require 'xcodeproj'

project_path = '/Users/sehej.ahuja/Developer/RestCue/RestCue.xcodeproj'
project = Xcodeproj::Project.open(project_path)
target = project.targets.first

# The script added bad references like 'RestCue/Views/BreathingToolView.swift' inside the 'RestCue/Views' group.
# Let's remove any file reference whose path starts with 'RestCue/Views/' or 'RestCue/'
project.files.each do |file|
  if file.path && file.path.include?('RestCue/Views/')
    puts "Removing bad reference: #{file.path}"
    file.remove_from_project
  end
end

project.save
puts "Cleaned up bad references."

def add_file_correctly(project, target, group_path, file_name)
  # Traverse the groups correctly
  group = project.main_group
  group_path.split('/').each do |subgroup|
    group = group.children.find { |c| c.display_name == subgroup || c.path == subgroup } || group.new_group(subgroup)
  end
  
  # When inside 'RestCue/Views', the file path should just be the file name, because the group already has the path.
  # Let's use set_source_tree to make sure it's relative to group.
  file_ref = group.new_file(file_name)
  target.source_build_phase.add_file_reference(file_ref)
  puts "Correctly added #{file_name} to #{group_path}"
end

add_file_correctly(project, target, 'RestCue/Views', 'BreathingToolView.swift')
add_file_correctly(project, target, 'RestCue/Views/Components', 'ResourceCard.swift')
add_file_correctly(project, target, 'RestCue/Views/Components', 'CaregiverArticleView.swift')

project.save
puts "Fixed project."

require 'xcodeproj'
project = Xcodeproj::Project.open('RestCue.xcodeproj')
target = project.targets.find { |t| t.name == 'RestCue' }

# Add ChatMessage.swift
models_group = project.main_group['RestCue']['Models']
file1 = models_group.files.find { |f| f.path == 'ChatMessage.swift' } || models_group.new_file('ChatMessage.swift')
target.source_build_phase.add_file_reference(file1) unless target.source_build_phase.files.any? { |f| f.file_ref == file1 }

# Add ChatbotViewModel.swift
vm_group = project.main_group['RestCue']['ViewModels']
file2 = vm_group.files.find { |f| f.path == 'ChatbotViewModel.swift' } || vm_group.new_file('ChatbotViewModel.swift')
target.source_build_phase.add_file_reference(file2) unless target.source_build_phase.files.any? { |f| f.file_ref == file2 }

# Add ChatbotView.swift and PersonalizationView.swift
views_group = project.main_group['RestCue']['Views']
file3 = views_group.files.find { |f| f.path == 'ChatbotView.swift' } || views_group.new_file('ChatbotView.swift')
target.source_build_phase.add_file_reference(file3) unless target.source_build_phase.files.any? { |f| f.file_ref == file3 }

file4 = views_group.files.find { |f| f.path == 'PersonalizationView.swift' } || views_group.new_file('PersonalizationView.swift')
target.source_build_phase.add_file_reference(file4) unless target.source_build_phase.files.any? { |f| f.file_ref == file4 }

# Remove CalibrationWizardView
cal_file = views_group.files.find { |f| f.path == 'CalibrationWizardView.swift' }
if cal_file
  build_file = target.source_build_phase.files.find { |f| f.file_ref == cal_file }
  target.source_build_phase.remove_build_file(build_file) if build_file
  cal_file.remove_from_project
end

# Add ModeManager.swift
services_group = project.main_group['RestCue']['Services']
file5 = services_group.files.find { |f| f.path == 'ModeManager.swift' } || services_group.new_file('ModeManager.swift')
target.source_build_phase.add_file_reference(file5) unless target.source_build_phase.files.any? { |f| f.file_ref == file5 }

# Add new alerts and streams
models_group = project.main_group['RestCue']['Models']
f1 = models_group.files.find { |f| f.path == 'AlertMessage.swift' } || models_group.new_file('AlertMessage.swift')
target.source_build_phase.add_file_reference(f1) unless target.source_build_phase.files.any? { |f| f.file_ref == f1 }

views_group = project.main_group['RestCue']['Views']
f2 = views_group.files.find { |f| f.path == 'AlertsView.swift' } || views_group.new_file('AlertsView.swift')
target.source_build_phase.add_file_reference(f2) unless target.source_build_phase.files.any? { |f| f.file_ref == f2 }

components_group = views_group['Components'] || views_group.new_group('Components')
f3 = components_group.files.find { |f| f.path == 'LiveSensorStreamView.swift' } || components_group.new_file('Components/LiveSensorStreamView.swift')
target.source_build_phase.add_file_reference(f3) unless target.source_build_phase.files.any? { |f| f.file_ref == f3 }

project.save
puts "Project updated successfully."

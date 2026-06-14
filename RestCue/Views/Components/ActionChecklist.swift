//
//  ActionChecklist.swift
//  RestCue
//
//  An interactive checklist of actionable steps the user can complete
//  during a grounding session. Each item features a numbered circle
//  that transitions to a green checkmark when tapped.
//

import SwiftUI

// MARK: - ActionChecklist

struct ActionChecklist: View {
    
    /// The list of action item descriptions.
    let items: [String]
    
    /// The set of checked item indices, bound to the parent view model.
    @Binding var checkedItems: Set<Int>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "checklist")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppTheme.primaryBlue)
                
                Text("YOUR ACTION PLAN")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.primaryBlue)
                    .tracking(1.2)
            }
            
            // Action items
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                actionRow(index: index, text: item)
            }
        }
        .cardStyle()
    }
    
    // MARK: - Action Row
    
    private func actionRow(index: Int, text: String) -> some View {
        let isChecked = checkedItems.contains(index)
        
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                if isChecked {
                    checkedItems.remove(index)
                } else {
                    checkedItems.insert(index)
                }
            }
        } label: {
            HStack(alignment: .top, spacing: 14) {
                // Numbered circle / checkmark
                ZStack {
                    Circle()
                        .fill(isChecked ? AppTheme.softGreen : AppTheme.iconCircleBg)
                        .frame(width: 32, height: 32)
                    
                    if isChecked {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        Text("\(index + 1)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                
                // Action text
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(isChecked ? AppTheme.secondaryText : AppTheme.bodyText)
                    .strikethrough(isChecked, color: AppTheme.secondaryText.opacity(0.5))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var checked: Set<Int> = [1]
    
    ZStack {
        AppTheme.background.ignoresSafeArea()
        
        ActionChecklist(
            items: [
                "Drink a glass of cold water to break the physical panic loop.",
                "Open your window or door to flush out the stagnant air.",
                "Focus on the breathing pattern below."
            ],
            checkedItems: $checked
        )
        .padding(.horizontal, AppTheme.screenPadding)
    }
}

//
//  Form.swift
//  ChatApp
//
//  Created by Tobias Fu on 5/8/26.
//

import SwiftUI

struct FormView: View {
    @Environment(\.editMode) private var editMode
    @State private var name = "Maria Ruiz"
    
    var body: some View {
        Form {
            if editMode?.wrappedValue.isEditing == true {
                TextField("Name", text: $name)
            } else {
                Text(name)
            }
        }
        .animation(nil, value: editMode?.wrappedValue)
        .toolbar { // Assumes embedding this view in a NavigationView.
            EditButton()
        }
    }
}
#Preview {
    NavigationStack {
        FormView()
    }
}

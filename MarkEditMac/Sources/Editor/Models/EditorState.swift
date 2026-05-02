//
//  EditorState.swift
//  MarkEditMac
//
//  Created by Jules on 2024.

import Foundation

struct EditorState {
  var hasFinishedLoading = false
  var hasUnfinishedAnimations = false
  var hasBeenEdited = false
  var mouseExitedWindow = false
  var nativeSearchQueryChanged = false
}

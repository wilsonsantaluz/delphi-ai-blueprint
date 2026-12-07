object RolesFrame: TRolesFrame
  Left = 0
  Top = 0
  Width = 900
  Height = 600
  Align = alClient
  object PageBody: TRhemCard
    Align = alClient
    object QueryHost: TPanel
      Align = alClient
      BevelOuter = bvNone
      object ToolbarCard: TRhemCard
        Align = alTop
        Height = 56
        object SearchBox: TRhemSearchBox
          Align = alLeft
          Width = 300
          TextHint = 'Search roles by name...'
          OnSearch = QueryChanged
        end
        object ButtonRefresh: TRhemButton
          Align = alRight
          Width = 108
          Height = 36
          Caption = 'Refresh'
          IconName = 'refresh'
          Kind = bkGhost
          OnClick = RefreshClick
        end
        object ButtonDelete: TRhemButton
          Align = alRight
          Width = 104
          Height = 36
          Caption = 'Delete'
          IconName = 'trash'
          Kind = bkDangerGhost
          OnClick = DeleteClick
        end
        object ButtonEdit: TRhemButton
          Align = alRight
          Width = 92
          Height = 36
          Caption = 'Edit'
          IconName = 'edit'
          Kind = bkSecondary
          OnClick = EditClick
        end
        object ButtonNew: TRhemButton
          Align = alRight
          Width = 92
          Height = 36
          Caption = 'New'
          IconName = 'plus'
          Kind = bkPrimary
          OnClick = NewClick
        end
      end
      object ListPager: TRhemPagination
        Align = alBottom
        Height = 44
        PageSize = 25
        OnChange = QueryChanged
      end
      object ListGrid: TRhemDataGrid
        Align = alClient
        KeyField = 'id'
        DataMode = dmServer
        EmptyTitle = 'No roles'
        EmptyDescription = 'Adjust the search or add a new record.'
        OnQueryChanged = QueryChanged
        Columns = <
          item
            Position = 0
            Text = 'Code'
            FieldName = 'code'
            Width = 180
          end
          item
            Position = 1
            Text = 'Display name'
            FieldName = 'display_name'
            Width = 260
          end
          item
            Position = 2
            Text = 'Permissions'
            FieldName = 'permissions_text'
            Sortable = False
            Width = 380
          end>
      end
    end
    object EditorCard: TRhemCard
      Align = alClient
      Title = 'New role'
      Description = 'Role codes are immutable identifiers used by permissions.'
      Visible = False
      object EditorScroll: TScrollBox
        Align = alClient
        BorderStyle = bsNone
        object PermissionsList: TCheckListBox
          Align = alTop
          Height = 260
        end
        object LabelPermissions: TLabel
          Align = alTop
          Width = 400
          Height = 20
          AutoSize = False
          Caption = 'Permissions'
        end
        object FieldDisplayName: TRhemFormField
          Align = alTop
          Height = 72
          Caption = 'Display name'
          Required = True
          object EditDisplayName: TEdit
            Left = 12
            Top = 30
            Width = 400
            Height = 25
          end
        end
        object FieldCode: TRhemFormField
          Align = alTop
          Height = 72
          Caption = 'Code'
          Required = True
          object EditCode: TEdit
            Left = 12
            Top = 30
            Width = 400
            Height = 25
          end
        end
      end
      object SaveBar: TPanel
        Align = alBottom
        Height = 56
        BevelOuter = bvNone
        object ButtonSave: TRhemButton
          Align = alRight
          Width = 108
          Height = 36
          Caption = 'Save'
          IconName = 'save'
          Kind = bkPrimary
          OnClick = SaveClick
        end
        object ButtonCancel: TRhemButton
          Align = alRight
          Width = 108
          Height = 36
          Caption = 'Cancel'
          IconName = 'x'
          Kind = bkSecondary
          OnClick = CancelClick
        end
      end
    end
  end
end

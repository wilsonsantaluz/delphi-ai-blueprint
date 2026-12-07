object RolesFrame: TRolesFrame
  Left = 0
  Top = 0
  Width = 900
  Height = 600
  Align = alClient
  object PageBody: TRhemCard
    Align = alClient
    object QueryHost: TRhemCard
      Variant = cvTransparent
      Padding.Left = 0
      Padding.Top = 0
      Padding.Right = 0
      Padding.Bottom = 0
      Align = alClient
      object ToolbarCard: TRhemCard
        Align = alTop
        Height = 56
        object SearchBox: TRhemSearchBox
          Margins.Bottom = 0
          Margins.Right = 8
          Margins.Top = 0
          Margins.Left = 0
          AlignWithMargins = True
          Align = alClient
          Width = 300
          TextHint = 'Search roles by name...'
          OnSearch = QueryChanged
        end
        object ButtonRefresh: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Align = alRight
          Width = 108
          Height = 36
          Caption = 'Refresh'
          IconName = 'refresh'
          Kind = bkGhost
          OnClick = RefreshClick
        end
        object ButtonDelete: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Align = alRight
          Width = 104
          Height = 36
          Caption = 'Delete'
          IconName = 'trash'
          Kind = bkDangerGhost
          OnClick = DeleteClick
        end
        object ButtonEdit: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Align = alRight
          Width = 92
          Height = 36
          Caption = 'Edit'
          IconName = 'edit'
          Kind = bkSecondary
          OnClick = EditClick
        end
        object ButtonNew: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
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
        Header.Options = [hoAutoResize, hoColumnResize, hoDblClickResize, hoHotTrack, hoOwnerDraw, hoVisible]
        Header.AutoSizeIndex = 2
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
        object FieldCode: TRhemFormField
          TabOrder = 0
          Top = 0
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 12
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
        object FieldDisplayName: TRhemFormField
          TabOrder = 1
          Top = 84
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 12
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
        object LabelPermissions: TLabel
          Top = 168
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 4
          Align = alTop
          Width = 400
          Height = 20
          AutoSize = False
          Caption = 'Permissions'
        end
        object PermissionsList: TCheckListBox
          BorderStyle = bsNone
          TabOrder = 2
          Top = 192
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 12
          Align = alTop
          Height = 190
        end
      end
      object SaveBar: TRhemCard
        AlignWithMargins = True
        Margins.Left = 0
        Margins.Top = 12
        Margins.Right = 0
        Margins.Bottom = 0
        Variant = cvTransparent
        Padding.Left = 0
        Padding.Top = 0
        Padding.Right = 0
        Padding.Bottom = 0
        Align = alBottom
        Height = 56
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
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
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

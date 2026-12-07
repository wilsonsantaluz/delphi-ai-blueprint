object CustomersFrame: TCustomersFrame
  Left = 0
  Top = 0
  Align = alClient
  Height = 561
  Width = 884
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  object PageBody: TRhemCard
    Left = 0
    Top = 0
    Width = 884
    Height = 561
    Align = alClient
    Padding.Left = 16
    Padding.Top = 16
    Padding.Right = 16
    Padding.Bottom = 16
    TabOrder = 0
    ExplicitWidth = 882
    ExplicitHeight = 553
    object QueryHost: TRhemCard
      Variant = cvTransparent
      Padding.Left = 0
      Padding.Top = 0
      Padding.Right = 0
      Padding.Bottom = 0
      Left = 16
      Top = 16
      Width = 852
      Height = 529
      Align = alClient
      TabOrder = 0
      ExplicitWidth = 850
      ExplicitHeight = 521
      object ToolbarCard: TRhemCard
        Left = 0
        Top = 0
        Width = 852
        Height = 68
        Align = alTop
        AutoSize = True
        Padding.Left = 16
        Padding.Top = 16
        Padding.Right = 16
        Padding.Bottom = 16
        TabOrder = 0
        ExplicitWidth = 850
        object SearchBox: TRhemSearchBox
          Margins.Bottom = 0
          Margins.Right = 8
          Margins.Top = 0
          Margins.Left = 0
          AlignWithMargins = True
          Left = 16
          Top = 16
          Width = 300
          Height = 36
          Text = ''
          TextHint = 'Search by name...'
          Align = alClient
          TabOrder = 0
          OnSearch = QueryChanged
        end
        object ButtonRefresh: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Left = 728
          Top = 16
          Width = 108
          Height = 36
          Cursor = crHandPoint
          Kind = bkGhost
          IconName = 'refresh'
          Align = alRight
          Caption = 'Refresh'
          TabOrder = 1
          OnClick = RefreshClick
          ExplicitLeft = 726
        end
        object ButtonDelete: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Left = 624
          Top = 16
          Width = 104
          Height = 36
          Cursor = crHandPoint
          Kind = bkDangerGhost
          IconName = 'trash'
          Align = alRight
          Caption = 'Delete'
          TabOrder = 2
          OnClick = DeleteClick
          ExplicitLeft = 622
        end
        object ButtonEdit: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Left = 440
          Top = 16
          Width = 92
          Height = 36
          Cursor = crHandPoint
          IconName = 'edit'
          Align = alRight
          Caption = 'Edit'
          TabOrder = 3
          OnClick = EditClick
          ExplicitLeft = 438
        end
        object ButtonExport: TRhemButton
          Left = 424
          Top = 16
          Width = 36
          Height = 36
          Cursor = crHandPoint
          Kind = bkGhost
          IconOnly = True
          IconName = 'download'
          Align = alRight
          Caption = 'Export CSV'
          TabOrder = 5
          OnClick = ExportClick
          ExplicitLeft = 422
        end
        object ButtonColumns: TRhemButton
          Left = 388
          Top = 16
          Width = 36
          Height = 36
          Cursor = crHandPoint
          Kind = bkGhost
          IconOnly = True
          IconName = 'columns'
          Align = alRight
          Caption = 'Columns'
          TabOrder = 6
          OnClick = ColumnsClick
          ExplicitLeft = 386
        end
        object ButtonFilter: TRhemButton
          Left = 352
          Top = 16
          Width = 36
          Height = 36
          Cursor = crHandPoint
          Kind = bkGhost
          IconOnly = True
          IconName = 'filter'
          Align = alRight
          Caption = 'Filter'
          TabOrder = 7
          OnClick = FilterClick
          ExplicitLeft = 350
        end
        object ButtonNew: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Left = 532
          Top = 16
          Width = 92
          Height = 36
          Cursor = crHandPoint
          Kind = bkPrimary
          IconName = 'plus'
          Align = alRight
          Caption = 'New'
          TabOrder = 4
          OnClick = NewClick
          ExplicitLeft = 530
        end
      end
      object ListPager: TRhemPagination
        Left = 0
        Top = 485
        Width = 852
        Height = 44
        Align = alBottom
        OnChange = QueryChanged
        ExplicitTop = 477
        ExplicitWidth = 850
      end
      object ListGrid: TRhemDataGrid
        Left = 0
        Top = 68
        Width = 852
        Height = 417
        DataMode = dmClient
        KeyField = 'id'
        StatusField = 'active'
        EmptyTitle = 'No customers'
        EmptyDescription = 'Adjust the search or add a new record.'
        Align = alClient
        Header.AutoSizeIndex = 0
        Header.Background = clWhitesmoke
        Header.Height = 42
        Header.MainColumn = -1
        Header.Options = [hoColumnResize, hoDblClickResize, hoHotTrack, hoOwnerDraw, hoVisible]
        TabOrder = 2
        TreeOptions.AutoOptions = [toAutoDropExpand, toAutoScrollOnExpand, toAutoSort, toAutoTristateTracking, toAutoHideButtons, toAutoDeleteMovedNodes]
        TreeOptions.MiscOptions = [toFullRepaintOnResize, toWheelPanning]
        TreeOptions.PaintOptions = [toHideFocusRect, toHotTrack, toThemeAware, toAlwaysHideSelection]
        TreeOptions.SelectionOptions = [toFullRowSelect, toRightClickSelect]
        OnQueryChanged = QueryChanged
        Columns = <
          item
            Position = 0
            Text = 'Name'
            FieldName = 'name'
            Width = 320
          end
          item
            Position = 1
            Text = 'E-mail'
            FieldName = 'email'
            Width = 320
          end>
      end
    end
    object EditorCard: TRhemCard
      Left = 16
      Top = 16
      Width = 852
      Height = 529
      Title = 'New customer'
      Description = 'Fields marked with * are required.'
      Align = alClient
      Padding.Left = 16
      Padding.Top = 16
      Padding.Right = 16
      Padding.Bottom = 16
      TabOrder = 1
      Visible = False
      ExplicitWidth = 850
      ExplicitHeight = 521
      object EditorScroll: TScrollBox
        Left = 16
        Top = 72
        Width = 820
        Height = 385
        Align = alClient
        BorderStyle = bsNone
        TabOrder = 0
        ExplicitWidth = 818
        ExplicitHeight = 377
        object FieldName: TRhemFormField
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 12
          Left = 0
          Top = 0
          Width = 820
          Height = 58
          Caption = 'Name'
          Required = True
          Align = alTop
          TabOrder = 0
          ExplicitWidth = 818
          object EditName: TEdit
            Left = 12
            Top = 29
            Width = 796
            Height = 21
            TabOrder = 0
          end
        end
        object FieldEmail: TRhemFormField
          AlignWithMargins = True
          Margins.Left = 0
          Margins.Top = 0
          Margins.Right = 12
          Margins.Bottom = 12
          Left = 0
          Top = 70
          Width = 820
          Height = 78
          Caption = 'E-mail'
          Description = 'Used for contact only.'
          Align = alTop
          TabOrder = 1
          ExplicitWidth = 818
          object EditEmail: TEdit
            Left = 12
            Top = 29
            Width = 796
            Height = 21
            TabOrder = 0
          end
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
        Left = 16
        Top = 457
        Width = 820
        Height = 56
        Align = alBottom
        TabOrder = 1
        ExplicitTop = 449
        ExplicitWidth = 818
        object ButtonSave: TRhemButton
          Left = 604
          Top = 0
          Width = 108
          Height = 36
          Cursor = crHandPoint
          Kind = bkPrimary
          IconName = 'save'
          Align = alRight
          Caption = 'Save'
          TabOrder = 0
          OnClick = SaveClick
          ExplicitLeft = 602
        end
        object ButtonCancel: TRhemButton
          AlignWithMargins = True
          Margins.Left = 8
          Margins.Top = 0
          Margins.Right = 0
          Margins.Bottom = 0
          Left = 712
          Top = 0
          Width = 108
          Height = 36
          Cursor = crHandPoint
          IconName = 'x'
          Align = alRight
          Caption = 'Cancel'
          TabOrder = 1
          OnClick = CancelClick
          ExplicitLeft = 710
        end
      end
    end
  end
end

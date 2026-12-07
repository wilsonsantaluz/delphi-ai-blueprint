object AuditList: TAuditList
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
    object ToolbarCard: TRhemCard
      Left = 16
      Top = 16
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
        Left = 16
        Top = 16
        Width = 320
        Height = 36
        Text = ''
        TextHint = 'Search audit events by action...'
        Align = alLeft
        TabOrder = 0
        OnSearch = QueryChanged
      end
      object ButtonRefresh: TRhemButton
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
    end
    object ListPager: TRhemPagination
      Left = 16
      Top = 501
      Width = 852
      Height = 44
      Align = alBottom
      OnChange = QueryChanged
      ExplicitTop = 493
      ExplicitWidth = 850
    end
    object ListGrid: TRhemDataGrid
      Left = 16
      Top = 84
      Width = 852
      Height = 417
      DataMode = dmServer
      KeyField = 'id'
      StatusField = 'active'
      EmptyTitle = 'No audit events'
      EmptyDescription = 'New events appear here as users work.'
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
          Text = 'Occurred at'
          FieldName = 'occurred_at'
          Kind = ckDateTime
          Width = 160
        end
        item
          Position = 1
          Text = 'Action'
          FieldName = 'action'
          Width = 180
        end
        item
          Position = 2
          Text = 'Entity'
          FieldName = 'entity_type'
          Kind = ckTwoLine
          SecondaryField = 'entity_id'
          Width = 170
        end
        item
          Position = 3
          Text = 'Actor'
          FieldName = 'actor_id'
          Width = 200
        end
        item
          Position = 4
          Text = 'Correlation'
          FieldName = 'correlation_id'
          Width = 220
        end>
    end
  end
end

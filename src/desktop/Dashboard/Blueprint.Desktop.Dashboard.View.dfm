object DashboardView: TDashboardView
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
    object MetricsHost: TRhemCard
      Variant = cvTransparent
      Padding.Left = 0
      Padding.Top = 0
      Padding.Right = 0
      Padding.Bottom = 0
      Left = 16
      Top = 16
      Width = 852
      Height = 104
      Align = alTop
      TabOrder = 0
      ExplicitWidth = 850
      object MetricAudit: TBlueprintMetricCard
        AlignWithMargins = True
        Left = 0
        Top = 0
        Width = 200
        Height = 104
        Margins.Left = 0
        Margins.Top = 0
        Margins.Right = 12
        Margins.Bottom = 0
        Tone = rtSuccess
        Title = '0'
        TitleIcon = 'list'
        Description = 'Audit events'
        Variant = cvElevated
        TitleStyle = tsMetric
        Align = alLeft
        Padding.Left = 16
        Padding.Top = 16
        Padding.Right = 16
        Padding.Bottom = 16
        TabOrder = 0
      end
      object MetricRoles: TBlueprintMetricCard
        AlignWithMargins = True
        Left = 212
        Top = 0
        Width = 200
        Height = 104
        Margins.Left = 0
        Margins.Top = 0
        Margins.Right = 12
        Margins.Bottom = 0
        Tone = rtWarning
        Title = '0'
        TitleIcon = 'shield'
        Description = 'Roles'
        Variant = cvElevated
        TitleStyle = tsMetric
        Align = alLeft
        Padding.Left = 16
        Padding.Top = 16
        Padding.Right = 16
        Padding.Bottom = 16
        TabOrder = 1
      end
      object MetricUsers: TBlueprintMetricCard
        AlignWithMargins = True
        Left = 424
        Top = 0
        Width = 200
        Height = 104
        Margins.Left = 0
        Margins.Top = 0
        Margins.Right = 12
        Margins.Bottom = 0
        Tone = rtInfo
        Title = '0'
        TitleIcon = 'user'
        Description = 'Users'
        Variant = cvElevated
        TitleStyle = tsMetric
        Align = alLeft
        Padding.Left = 16
        Padding.Top = 16
        Padding.Right = 16
        Padding.Bottom = 16
        TabOrder = 2
      end
      object MetricCustomers: TBlueprintMetricCard
        AlignWithMargins = True
        Left = 636
        Top = 0
        Width = 200
        Height = 104
        Margins.Left = 0
        Margins.Top = 0
        Margins.Right = 0
        Margins.Bottom = 0
        Tone = rtAccent
        Title = '0'
        TitleIcon = 'users'
        Description = 'Customers'
        Variant = cvElevated
        TitleStyle = tsMetric
        Align = alLeft
        Padding.Left = 16
        Padding.Top = 16
        Padding.Right = 16
        Padding.Bottom = 16
        TabOrder = 3
      end
    end
    object ActivityCard: TRhemCard
      AlignWithMargins = True
      Left = 16
      Top = 136
      Width = 852
      Height = 409
      Margins.Left = 0
      Margins.Top = 16
      Margins.Right = 0
      Margins.Bottom = 0
      Title = 'Recent activity'
      Description = 'Latest audit events produced by the API.'
      Align = alClient
      Padding.Left = 16
      Padding.Top = 16
      Padding.Right = 16
      Padding.Bottom = 16
      TabOrder = 1
      ExplicitWidth = 850
      ExplicitHeight = 401
      object ActivityPager: TRhemPagination
        Left = 16
        Top = 349
        Width = 820
        Height = 44
        Align = alBottom
        OnChange = ActivityQueryChanged
        ExplicitTop = 341
        ExplicitWidth = 818
      end
      object ActivityGrid: TRhemDataGrid
        Left = 16
        Top = 72
        Width = 820
        Height = 277
        DataMode = dmServer
        KeyField = 'id'
        StatusField = 'active'
        EmptyTitle = 'No audit events yet'
        EmptyDescription = 'Change a record to populate the audit trail.'
        Align = alClient
        Header.AutoSizeIndex = 4
        Header.Background = clWhitesmoke
        Header.Height = 42
        Header.MainColumn = -1
        Header.Options = [hoAutoResize, hoColumnResize, hoDblClickResize, hoHotTrack, hoOwnerDraw, hoVisible]
        TabOrder = 1
        TreeOptions.AutoOptions = [toAutoDropExpand, toAutoScrollOnExpand, toAutoSort, toAutoTristateTracking, toAutoHideButtons, toAutoDeleteMovedNodes]
        TreeOptions.MiscOptions = [toFullRepaintOnResize, toWheelPanning]
        TreeOptions.PaintOptions = [toHideFocusRect, toHotTrack, toThemeAware, toAlwaysHideSelection]
        TreeOptions.SelectionOptions = [toFullRowSelect, toRightClickSelect]
        OnQueryChanged = ActivityQueryChanged
        Columns = <
          item
            Position = 0
            Text = 'When'
            FieldName = 'occurred_at'
            Kind = ckDateTime
            Width = 150
          end
          item
            Position = 1
            Text = 'Action'
            FieldName = 'action'
            Width = 150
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
            Width = 130
          end
          item
            Position = 4
            Text = 'Correlation'
            FieldName = 'correlation_id'
            Width = 200
          end>
      end
    end
  end
end

object BlueprintMainForm: TBlueprintMainForm
  Left = 0
  Top = 0
  Caption = 'Delphi AI Blueprint'
  ClientHeight = 680
  ClientWidth = 1100
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 15
  object Sidebar: TRhemCard
    AlignWithMargins = True
    Margins.Left = 12
    Margins.Top = 12
    Margins.Right = 0
    Margins.Bottom = 12
    Left = 0
    Top = 0
    Width = 220
    Height = 680
    Title = 'Blueprint'
    TitleIcon = 'layers'
    Align = alLeft
    Padding.Left = 16
    Padding.Top = 16
    Padding.Right = 16
    Padding.Bottom = 16
    TabOrder = 0
    ExplicitHeight = 672
    object ButtonCollapse: TRhemButton
      Left = 172
      Top = 14
      Width = 36
      Height = 36
      Cursor = crHandPoint
      Hint = 'Collapse menu'
      ShowHint = True
      Kind = bkGhost
      IconOnly = True
      IconName = 'collapse'
      Caption = 'Menu'
      TabOrder = 11
      OnClick = CollapseClick
    end
    object UserLabel: TLabel
      Left = 12
      Top = 500
      Width = 62
      Height = 20
      Caption = 'Signed in'
      Transparent = True
      WordWrap = True
    end
    object MenuDashboard: TBlueprintNavButton
      Left = 12
      Top = 72
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'dashboard'
      Caption = 'Dashboard'
      TabOrder = 0
      OnClick = NavigateClick
      Route = 'dashboard'
    end
    object MenuCustomers: TBlueprintNavButton
      Left = 12
      Top = 112
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'users'
      Caption = 'Customers'
      TabOrder = 1
      OnClick = NavigateClick
      Route = 'customers'
    end
    object MenuUsers: TBlueprintNavButton
      Left = 12
      Top = 152
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'user'
      Caption = 'Users'
      TabOrder = 2
      OnClick = NavigateClick
      Route = 'users'
    end
    object MenuRoles: TBlueprintNavButton
      Left = 12
      Top = 192
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'shield'
      Caption = 'Roles'
      TabOrder = 3
      OnClick = NavigateClick
      Route = 'roles'
    end
    object MenuAudit: TBlueprintNavButton
      Left = 12
      Top = 232
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'list'
      Caption = 'Audit'
      TabOrder = 4
      OnClick = NavigateClick
      Route = 'audit'
    end
    object MenuLogs: TBlueprintNavButton
      Left = 12
      Top = 272
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'bolt'
      Caption = 'System logs'
      TabOrder = 5
      OnClick = NavigateClick
      Route = 'logs'
    end
    object MenuSettings: TBlueprintNavButton
      Left = 12
      Top = 312
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'settings'
      Caption = 'Settings'
      TabOrder = 6
      OnClick = NavigateClick
      Route = 'settings'
    end
    object MenuAbout: TRhemButton
      Left = 12
      Top = 352
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkGhost
      IconName = 'info'
      Caption = 'About'
      TabOrder = 7
      OnClick = AboutClick
    end
    object ButtonLight: TRhemButton
      Left = 12
      Top = 548
      Width = 94
      Height = 36
      Cursor = crHandPoint
      IconName = 'sun'
      Caption = 'Light'
      TabOrder = 8
      OnClick = LightClick
    end
    object ButtonDark: TRhemButton
      Left = 112
      Top = 548
      Width = 94
      Height = 36
      Cursor = crHandPoint
      IconName = 'moon'
      Caption = 'Dark'
      TabOrder = 9
      OnClick = DarkClick
    end
    object ButtonLogout: TRhemButton
      Left = 12
      Top = 604
      Width = 195
      Height = 36
      Cursor = crHandPoint
      Kind = bkDangerGhost
      IconName = 'arrow-left'
      Caption = 'Sign out'
      TabOrder = 10
      OnClick = LogoutClick
    end
  end
  object ContentCard: TRhemCard
    AlignWithMargins = True
    Margins.Left = 12
    Margins.Top = 12
    Margins.Right = 12
    Margins.Bottom = 12
    Left = 220
    Top = 0
    Width = 880
    Height = 680
    Title = 'Dashboard'
    TitleIcon = 'dashboard'
    Align = alClient
    Padding.Left = 16
    Padding.Top = 16
    Padding.Right = 16
    Padding.Bottom = 16
    TabOrder = 1
    ExplicitWidth = 878
    ExplicitHeight = 672
  end
end

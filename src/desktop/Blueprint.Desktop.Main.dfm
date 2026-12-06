object BlueprintMainForm: TBlueprintMainForm
  Left = 0
  Top = 0
  Caption = 'Delphi AI Blueprint'
  ClientHeight = 680
  ClientWidth = 1100
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  object Sidebar: TRhemCard
    Left = 0
    Top = 0
    Width = 220
    Height = 680
    Align = alLeft
    Title = 'Blueprint'
    TitleIcon = 'layers'
    object MenuDashboard: TRhemButton
      Tag = 0
      Left = 12
      Top = 72
      Width = 195
      Height = 36
      Caption = 'Dashboard'
      IconName = 'dashboard'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuCustomers: TRhemButton
      Tag = 1
      Left = 12
      Top = 112
      Width = 195
      Height = 36
      Caption = 'Customers'
      IconName = 'users'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuUsers: TRhemButton
      Tag = 2
      Left = 12
      Top = 152
      Width = 195
      Height = 36
      Caption = 'Users'
      IconName = 'user'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuRoles: TRhemButton
      Tag = 3
      Left = 12
      Top = 192
      Width = 195
      Height = 36
      Caption = 'Roles'
      IconName = 'shield'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuAudit: TRhemButton
      Tag = 4
      Left = 12
      Top = 232
      Width = 195
      Height = 36
      Caption = 'Audit'
      IconName = 'list'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuLogs: TRhemButton
      Tag = 5
      Left = 12
      Top = 272
      Width = 195
      Height = 36
      Caption = 'System logs'
      IconName = 'bolt'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuSettings: TRhemButton
      Tag = 6
      Left = 12
      Top = 312
      Width = 195
      Height = 36
      Caption = 'Settings'
      IconName = 'settings'
      Kind = bkGhost
      OnClick = NavigateClick
    end
    object MenuAbout: TRhemButton
      Left = 12
      Top = 352
      Width = 195
      Height = 36
      Caption = 'About'
      IconName = 'info'
      Kind = bkGhost
      OnClick = AboutClick
    end
    object UserLabel: TLabel
      Left = 12
      Top = 500
      Width = 195
      Height = 40
      Caption = 'Signed in'
      Transparent = True
      WordWrap = True
    end
    object ButtonLight: TRhemButton
      Left = 12
      Top = 548
      Width = 94
      Height = 36
      Caption = 'Light'
      IconName = 'sun'
      Kind = bkSecondary
      OnClick = LightClick
    end
    object ButtonDark: TRhemButton
      Left = 112
      Top = 548
      Width = 94
      Height = 36
      Caption = 'Dark'
      IconName = 'moon'
      Kind = bkSecondary
      OnClick = DarkClick
    end
    object ButtonLogout: TRhemButton
      Left = 12
      Top = 604
      Width = 195
      Height = 36
      Caption = 'Sign out'
      IconName = 'arrow-left'
      Kind = bkDangerGhost
      OnClick = LogoutClick
    end
  end
  object ContentCard: TRhemCard
    Left = 220
    Top = 0
    Width = 880
    Height = 680
    Align = alClient
    Title = 'Dashboard'
    TitleIcon = 'dashboard'
  end
end

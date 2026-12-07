object SettingsView: TSettingsView
  Left = 0
  Top = 0
  Width = 900
  Height = 600
  Align = alClient
  object PageBody: TRhemCard
    Align = alClient
    object AppearanceCard: TRhemCard
      Align = alTop
      Height = 268
      Title = 'Appearance'
      Description = 'Theme and palette are stored per user by the API.'
      Variant = cvCard
      AutoSize = False
      object BtnLight: TRhemButton
        Left = 16
        Top = 88
        Width = 120
        Height = 36
        Caption = 'Light'
        IconName = 'sun'
        Kind = bkSecondary
        OnClick = LightClick
      end
      object BtnDark: TRhemButton
        Left = 144
        Top = 88
        Width = 120
        Height = 36
        Caption = 'Dark'
        IconName = 'moon'
        Kind = bkSecondary
        OnClick = DarkClick
      end
      object LabelPalette: TLabel
        Left = 16
        Top = 134
        Width = 60
        Height = 20
        AutoSize = False
        Caption = 'Palette'
      end
      object PaletteBox: TComboBox
        Left = 16
        Top = 156
        Width = 220
        Height = 25
        Style = csDropDownList
      end
      object BtnSave: TRhemButton
        Left = 16
        Top = 200
        Width = 130
        Height = 36
        Caption = 'Save'
        IconName = 'save'
        Kind = bkPrimary
        OnClick = SaveClick
      end
      object Status: TRhemStatusIndicator
        Left = 160
        Top = 204
        Width = 380
        Height = 28
        Visible = False
        Style = ssPill
        Tone = rtSuccess
      end
    end
    object AboutCard: TRhemCard
      Align = alClient
      Title = 'About'
      Description = 'Delphi AI Blueprint demo'
      Variant = cvSubtle
      AutoSize = False
      AlignWithMargins = True
      Margins.Left = 0
      Margins.Top = 16
      Margins.Right = 0
      Margins.Bottom = 0
      object AboutText: TLabel
        Transparent = True
        Align = alTop
        Height = 120
        AutoSize = False
        AlignWithMargins = True
        Margins.Left = 16
        Margins.Top = 8
        Margins.Right = 16
        Margins.Bottom = 0
        WordWrap = True
        Caption = 'Reference application for Delphi 13 Florence: Dext REST API, Trysil repository layer, Firebird 5 Embedded database and Rhema VCL desktop. Domain and application layers do not depend on the UI, the HTTP framework or the database driver.'
      end
    end
  end
end

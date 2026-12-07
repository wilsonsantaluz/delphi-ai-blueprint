object LogsList: TLogsList
  Left = 0
  Top = 0
  Width = 900
  Height = 600
  Align = alClient
  object PageBody: TRhemCard
    Align = alClient
    object ToolbarCard: TRhemCard
      Align = alTop
      Height = 56
      object SearchBox: TRhemSearchBox
        Align = alLeft
        Width = 320
        TextHint = 'Search logs by event or message...'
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
      EmptyTitle = 'No log entries'
      EmptyDescription = 'Technical events appear here as the API works.'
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
          Text = 'Level'
          FieldName = 'level'
          Kind = ckStatus
          Width = 100
        end
        item
          Position = 2
          Text = 'Event'
          FieldName = 'event_name'
          Width = 200
        end
        item
          Position = 3
          Text = 'Message'
          FieldName = 'message'
          Kind = ckTwoLine
          Width = 340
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

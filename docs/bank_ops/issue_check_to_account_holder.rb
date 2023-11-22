account_id = 13_050
a = Account.find(13_050)
closer = Accounts::IssueCheckForClosing.new(account: a)
closer.process

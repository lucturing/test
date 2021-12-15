class BackfillBankCheckIssueAbility < ActiveRecord::Migration[6.1]
  def change
    piermont = Bank.find_by(name: 'Piermont Bank')
    piermont&.update(check_issue: true)
  end
end

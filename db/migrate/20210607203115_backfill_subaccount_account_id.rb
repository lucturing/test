class BackfillSubaccountAccountId < ActiveRecord::Migration[6.1]
  def change
    Subaccount.includes(creator: :accounts).find_each do |subaccount|
      subaccount.update!(
        type: 'Goal', account_id: subaccount.primary_account&.id
      )
    end
  end
end

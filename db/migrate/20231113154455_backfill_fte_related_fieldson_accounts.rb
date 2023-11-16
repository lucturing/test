class BackfillFteRelatedFieldsonAccounts < ActiveRecord::Migration[7.0]
  def change
    Account.update_all(
      <<~SQL
        has_had_bill = (
          SELECT
            COUNT(*) > 0
          FROM
            bills
          WHERE
            account_id = accounts.id
        ),
        has_had_goal = (
          SELECT
            COUNT(*) > 0
          FROM
            subaccounts
          WHERE
            type = 'Goal' AND
            account_id = accounts.id
        ),
        has_had_transfer = (
          SELECT
            COUNT(*) > 0
          FROM
            transfers
          WHERE
            account_id = accounts.id
          )
      SQL
    )
  end
end

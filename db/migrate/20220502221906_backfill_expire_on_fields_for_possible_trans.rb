class BackfillExpireOnFieldsForPossibleTrans < ActiveRecord::Migration[6.1]
  def change
    PossibleTran.update_all("expire_on = display_date")
  end
end

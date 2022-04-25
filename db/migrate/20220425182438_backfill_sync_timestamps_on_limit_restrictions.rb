class BackfillSyncTimestampsOnLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    LimitRestriction.update_all(
      'amount_updated_at = updated_at'
    )
  end
end

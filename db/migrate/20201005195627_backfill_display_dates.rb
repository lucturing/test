class BackfillDisplayDates < ActiveRecord::Migration[6.0]
  def change
    Tran.update_all('display_date = occurred_at')
  end
end

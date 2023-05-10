class BackfillResultTypeOnRis < ActiveRecord::Migration[6.1]
  def change
    RecurringItemStream.where.not(result_id: nil).update_all(result_type: 'Bill')
  end
end

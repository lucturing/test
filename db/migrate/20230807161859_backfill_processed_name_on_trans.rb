class BackfillProcessedNameOnTrans < ActiveRecord::Migration[7.0]
  def change
    Tran.where(name_editor_id: nil, created_at: 4.months.ago..Time.current).update_all('processed_name = name')
  end
end

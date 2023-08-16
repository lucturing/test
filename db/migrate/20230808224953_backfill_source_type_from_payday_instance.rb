class BackfillSourceTypeFromPaydayInstance < ActiveRecord::Migration[7.0]
  def change
    Transfer.where(source_type: 'PaydayInstance').update_all(source_type: 'AutomationInstance')
  end
end

class RenamePaydayPolymorphs < ActiveRecord::Migration[7.0]
  def change
    Alert.where(source_type: 'PaydayInstance').update_all(source_type: 'AutomationInstance')
    PredictionItem.where(source_type: 'PaydayInstance').update_all(source_type: 'AutomationInstance')
  end
end

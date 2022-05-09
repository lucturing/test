class AddAutosaveAfterCompletedToSubaccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :subaccounts, :autosave_after_completed, :boolean, default: false
  end
end

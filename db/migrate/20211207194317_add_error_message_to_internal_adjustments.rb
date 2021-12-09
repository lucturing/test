class AddErrorMessageToInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_adjustments, :error_message, :string
  end
end

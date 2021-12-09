class AddReasonToInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_adjustments, :reason, :text
  end
end

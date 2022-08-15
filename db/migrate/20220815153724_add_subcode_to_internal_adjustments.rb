class AddSubcodeToInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_adjustments, :subcode, :string
  end
end

class AddBypassAchLimitToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :bypass_ach_limit, :boolean, null: false, default: false
  end
end

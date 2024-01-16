class AddSkipFeesToTraces < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :force_skip_fees, :boolean, null: false, default: false
  end
end

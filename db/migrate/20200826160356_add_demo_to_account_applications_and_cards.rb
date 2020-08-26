class AddDemoToAccountApplicationsAndCards < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications,
               :demo,
               :boolean,
               default: false, null: false
    add_column :cards, :demo, :boolean, default: false, null: false
    add_index :account_applications, :demo
    add_index :cards, :demo
  end
end

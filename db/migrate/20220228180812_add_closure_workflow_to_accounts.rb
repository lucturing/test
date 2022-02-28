class AddClosureWorkflowToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :closure_workflow, :string, default: 'standard'
  end
end

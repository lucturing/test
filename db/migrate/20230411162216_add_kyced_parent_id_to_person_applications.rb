class AddKycedParentIdToPersonApplications < ActiveRecord::Migration[6.1]
  def change
    add_column :person_applications, :kyced_parent_id, :integer
  end
end

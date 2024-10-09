class RemoveUniquenessConstraintOnPaycheckStreams < ActiveRecord::Migration[7.0]
  def change
    remove_index :paycheck_streams,
                 name: 'index_paycheck_streams_on_company_id_and_name_and_account_id'
    # TODO: Add after backfill complete:
    # add_index :paycheck_streams,
    #           %i[company_external_id name company_name account_id],
    #           unique: true,
    #           name: 'index_paycheck_streams_on_company_and_name_and_account_id'
  end
end

class RestoreUniquenessConstraintOnPaycheckStreams < ActiveRecord::Migration[7.0]
  def change
    add_index :paycheck_streams,
              %i[company_external_id name company_name account_id],
              unique: true,
              name: 'index_paycheck_streams_on_company_and_name_and_account_id'
  end
end

# == Schema Information
#
# Table name: tax_documents
#
#  id                       :bigint           not null, primary key
#  deleted_at               :datetime
#  document_type            :string           default("1099"), not null
#  external_status          :string
#  is_correction            :boolean          default(FALSE), not null
#  ready_at                 :datetime
#  rehosted_at              :datetime
#  requested_at             :datetime
#  year                     :integer          not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  external_id              :string
#  original_tax_document_id :integer
#  statement_id             :integer
#
# Indexes
#
#  index_tax_documents_on_account_id_and_year  (account_id,year)
#
class TaxDocument < ApplicationRecord
  belongs_to :account
  belongs_to :statement, optional: true

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :ready_for_filing,
        lambda {
          not_deleted.where(external_status: 'ready_for_filing')
        }

  def upstream_data
    @upstream_data ||= account.vault_client.tax_document_api.get(
      account_id: account.tp_id, id: external_id
    )&.data
  end

  def updater
    @updater ||= TaxDocuments::Updater.new(tax_document: self)
  end

  def update_from_source
    updater.process
  end
end

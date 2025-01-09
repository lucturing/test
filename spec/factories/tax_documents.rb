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
FactoryBot.define do
  factory :tax_document do
    year { 1 }
    account_id { 1 }
    document_type { "MyString" }
    external_id { "MyString" }
    external_status { "MyString" }
    requested_at { "2025-01-08 15:35:21" }
    ready_at { "2025-01-08 15:35:21" }
    deleted_at { "2025-01-08 15:35:21" }
    is_correction { false }
    original_tax_document_id { 1 }
  end
end

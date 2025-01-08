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
require 'rails_helper'

RSpec.describe TaxDocument, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end

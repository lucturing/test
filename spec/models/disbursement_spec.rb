# == Schema Information
#
# Table name: disbursements
#
#  id           :bigint           not null, primary key
#  effects      :jsonb            not null
#  processed_at :datetime
#  source_type  :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#  source_id    :integer
#
# Indexes
#
#  index_disbursements_on_creator_id                 (creator_id)
#  index_disbursements_on_processed_at               (processed_at)
#  index_disbursements_on_source_id_and_source_type  (source_id,source_type)
#
require 'rails_helper'

RSpec.describe Disbursement, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end

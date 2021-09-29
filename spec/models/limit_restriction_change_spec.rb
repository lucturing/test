# == Schema Information
#
# Table name: limit_restriction_changes
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer
#  creator_type         :string
#  notes                :string
#  process_on           :date
#  processed_at         :datetime
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  creator_id           :integer
#  limit_restriction_id :bigint
#
# Indexes
#
#  by_lre_and_processed_at                          (limit_restriction_id,processed_at)
#  index_limit_restriction_changes_on_process_on    (process_on)
#  index_limit_restriction_changes_on_processed_at  (processed_at)
#
require 'rails_helper'

RSpec.describe LimitRestrictionChange, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end

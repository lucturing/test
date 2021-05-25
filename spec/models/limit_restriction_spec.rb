# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  activate_at         :datetime         not null
#  activated_at        :datetime         not null
#  amount_in_cents     :integer          not null
#  creator_notes       :string           not null
#  creator_type        :string           not null
#  decactivate_at      :datetime         not null
#  decactivated_at     :datetime         not null
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer          not null
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_activate_at          (activate_at)
#  index_limit_restrictions_on_activated_at         (activated_at)
#  index_limit_restrictions_on_decactivate_at       (decactivate_at)
#  index_limit_restrictions_on_decactivated_at      (decactivated_at)
#  index_limit_restrictions_on_limit_type           (limit_type)
#  index_limit_restrictions_on_limited_object_id    (limited_object_id)
#  index_limit_restrictions_on_limited_object_type  (limited_object_type)
#  index_limit_restrictions_on_period               (period)
#
require 'rails_helper'

RSpec.describe LimitRestriction, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end

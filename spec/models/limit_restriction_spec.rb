# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  amount_in_cents     :integer          not null
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_limit_type  (limit_type)
#  index_limit_restrictions_on_period      (period)
#  limit_restrictions_type_lookup          (limited_object_type,limited_object_id,limit_type)
#
require 'rails_helper'

RSpec.describe LimitRestriction, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:limited_object) { create(:card, account: account) }
  let(:now) { Time.current }

  let(:limit_restriction) do
    described_class.create(
      limited_object: limited_object,
      activate_on: now,
      deactivate_on: 1.days.from_now,
      deactivated_at: nil
    )
  end

  it { should belong_to(:limited_object) }
end

# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  activate_on         :date             not null
#  activated_at        :datetime
#  amount_in_cents     :integer          not null
#  creator_notes       :string           not null
#  creator_type        :string           not null
#  deactivate_on       :date
#  deactivated_at      :datetime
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
#  index_limit_restrictions_on_activate_on                      (activate_on)
#  index_limit_restrictions_on_activated_at                     (activated_at)
#  index_limit_restrictions_on_activated_at_and_deactivated_at  (activated_at,deactivated_at)
#  index_limit_restrictions_on_deactivate_on                    (deactivate_on)
#  index_limit_restrictions_on_deactivated_at                   (deactivated_at)
#  index_limit_restrictions_on_limit_type                       (limit_type)
#  index_limit_restrictions_on_period                           (period)
#  limit_restrictions_type_lookup                               (limited_object_type,limited_object_id,limit_type)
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

  it { should belong_to(:creator) }
  it { should belong_to(:limited_object) }

  describe '#activate!' do
    it 'activates the limit' do
      Timecop.freeze now do
        expect(limit_restriction.activated_at).to eq nil
        limit_restriction.activate!
        expect(limit_restriction.activated_at).to eq now
      end
    end

    it 'doesnt activate before the activation date' do
      limit_restriction.update(activate_on: 2.weeks.from_now)
      expect(limit_restriction.activated_at).to eq nil
      limit_restriction.activate!
      expect(limit_restriction.activated_at).to eq nil
    end

    it 'doesnt activate if its been deactivated previously' do
      Timecop.freeze now do
        limit_restriction.update(deactivated_at: 1.days.ago)
        limit_restriction.activate!
        expect(limit_restriction.deactivated_at).to eq 1.days.ago
      end
    end

    it 'doesnt activate if the deactivation date has passed' do
      limit_restriction.update(deactivate_on: 2.days.ago)
      allow(limit_restriction).to receive(:activate!).and_return false
      expect { limit_restriction.activate! }.to_not change {
                      limit_restriction.activated_at
                    }
    end
  end

  describe '#deactivate' do
    it 'deactivates the limit' do
      Timecop.freeze now do
        limit_restriction.update(activated_at: 1.days.ago)
        expect(limit_restriction.deactivated_at).to eq nil
        limit_restriction.deactivate!
        expect(limit_restriction.deactivated_at).to eq now
      end
    end

    it 'doesnt deactivate if the limit isnt active' do
      limit_restriction.update(activated_at: nil)
      allow(limit_restriction).to receive(:deactivate!).and_return false
      expect { limit_restriction.deactivate! }.to_not change {
                      limit_restriction.deactivated_at
                    }
    end
  end

  describe '#reactivate!' do
    it 'reactivates a limit' do
      limit_restriction.update(deactivated_at: 1.days.ago)
      expect(limit_restriction.deactivated_at).to_not eq nil
      limit_restriction.reactivate!
      expect(limit_restriction.deactivated_at).to eq nil
    end
  end

  it 'doesnt reactivate if limit was never deactivated' do
    limit_restriction.update(deactivated_at: 1.days.ago)
    allow(limit_restriction).to receive(:reactivate!).and_return false
    expect { limit_restriction.reactivate! }.to_not change {
                    limit_restriction.deactivated_at
                  }
  end
end

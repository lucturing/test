# == Schema Information
#
# Table name: limit_restrictions
#
#  id                  :bigint           not null, primary key
#  amount_in_cents     :integer          not null
#  amount_updated_at   :datetime
#  last_synced_at      :datetime
#  limit_type          :string           not null
#  limited_object_type :string           not null
#  period              :string           not null
#  restricted_mccs     :text             default([]), is an Array
#  revert_on           :date
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  admin_overrider_id  :integer
#  limited_object_id   :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_limit_type  (limit_type)
#  index_limit_restrictions_on_period      (period)
#  index_limit_restrictions_on_revert_on   (revert_on)
#  unique_limit_restriction_lockout        (limited_object_type,limited_object_id,limit_type,period) UNIQUE
#
require 'rails_helper'

RSpec.describe LimitRestriction, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:limited_object) { create(:card, account: account) }
  let(:now) { Time.current }

  let(:limit_restriction) do
    create :limit_restriction, period: :day, amount_in_cents: 100_00
  end

  it { should belong_to(:limited_object) }

  it 'stores when amount changes' do
    expect { limit_restriction.update(period: 'week') }.to_not(
      change { limit_restriction.reload.amount_updated_at }
    )

    expect { limit_restriction.update(amount_in_cents: 200_00) }.to(
      change { limit_restriction.reload.amount_updated_at }
    )
  end

  context 'when amount in cents changes' do
    include ActiveJob::TestHelper

    let(:limit_restriction) do
      build :limit_restriction, period: :day, amount_in_cents: 100_00
    end
    before do
      allow(limit_restriction).to receive(
        :enqueue_backup_tp_sync
      ).and_return true
    end

    it 'enqueues a sync job' do
      expect { limit_restriction.save }.to have_enqueued_job(::Limits::SyncJob)
        .with(limit_restriction_id: a_kind_of(Integer))

      expect {
        limit_restriction.update(period: 'week')
      }.to_not have_enqueued_job

      expect { limit_restriction.update(amount_in_cents: 99_99) }.to(
        have_enqueued_job(::Limits::SyncJob).with(
          limit_restriction_id: limit_restriction.id
        )
      )
    end

    after do
      clear_enqueued_jobs
      clear_performed_jobs
    end
  end

  describe '.limited_limit_type?' do
    it 'returns true if the type is in the limited limit types' do
      expect(
        described_class.limited_limit_type?(
          LimitRestriction::LIMITED_LIMIT_TYPES.first
        )
      ).to eq true
    end

    it 'raises an error if the type isnt in the limited set' do
      expect {
        described_class.limited_limit_type?('im not here homie')
      }.to raise_error Exception
    end
  end

  describe '.range_for' do
    it 'returns the expected for day' do
      expect(described_class.range_for('day')).to eq 1.day.ago
           .beginning_of_day..Date.current.end_of_day
    end

    it 'returns the expected for day' do
      expect(described_class.range_for('week')).to eq 7.days.ago
           .beginning_of_day..Date.current.end_of_day
    end

    it 'returns the expected for day' do
      expect(described_class.range_for('month')).to eq 30.days.ago
           .beginning_of_day..Date.current.end_of_day
    end
  end
end

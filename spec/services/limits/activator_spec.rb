require 'rails_helper'

RSpec.describe Limits::Activator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limited_object) { create(:card, account: account) }

  let(:limit_restriction) do
    build(
      :limit_restriction,
      creator: user,
      limited_object: limited_object,
      period: 'day',
      amount_in_cents: 50_000,
      activate_on: Time.current,
      deactivate_on: 12.years.from_now,
      limit_type: 'card'
    )
  end

  let(:subject) { described_class.new(limit_restriction: limit_restriction) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'activates the limit with valid params' do
      expect(limit_restriction.activated_at).to eq nil
      subject.process
      expect(subject.errors).to eq []
      expect(limit_restriction.activated_at).to_not eq nil
    end

    it 'wont activate with bad limit restriction object' do
      limit_restriction.limited_object = nil
      r = described_class.new(limit_restriction: limit_restriction)

      r.process
      expect(r.errors).to be_present
      expect(r.limit_restriction.activated_at).to eq nil
    end

    context 'when previous limit restrictions do exist' do
      let!(:previous_lr) do
        create(
          :limit_restriction,
          creator: user,
          limited_object: limited_object,
          amount_in_cents: 6_000_000,
          activated_at: 2.days.ago
        )
      end

      it 'rollsback to previous limit if new limit cannot be activated' do
        limit_restriction.update(deactivated_at: 1.days.ago)
        r = described_class.new(limit_restriction: limit_restriction)
        r.process
        expect(r.errors).to eq [
             {
               field: 'limited_object_id',
               error: 'Limit Restriction could not be activated. Rolling back'
             }
           ]
        expect(previous_lr.reload.deactivated_at).to eq nil
        expect(limit_restriction.persisted?).to eq false
      end
    end

    context 'when previous limit restrictions dont exist' do
      it 'returns an error if the last lr cannot be reactivated' do
        limit_restriction.update(deactivated_at: 1.hour.ago)
        r =
          described_class.new(
            params: params,
            limit_restriction: limit_restriction
          )
        r.process
        expect(r.errors).to eq [
             {
               field: 'limited_object_id',
               error:
                 'limit creation failed and rollback could not occur, admin has been notified'
             }
           ]
      end
    end
  end
end

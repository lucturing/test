require 'rails_helper'

RSpec.describe Limits::Activator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limited_object) { create(:card, account: account) }

  let(:params) do
    OpenStruct.new(
      limit_type: 'card',
      limited_object: limited_object,
      period: 'day',
      amount_in_cents: 50_000,
      activate_on: Time.now,
      deactivate_on: 12.years.from_now
    )
  end

  let(:limit_restriction) do
    create(:limit_restriction, creator: user, limited_object: limited_object)
  end

  let(:subject) do
    described_class.new(params: params, limit_restriction: limit_restriction)
  end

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
      r =
        described_class.new(
          params: params,
          limit_restriction: limit_restriction
        )
      limit_restriction.update(limited_object: nil)

      r.process
      expect(r.errors).to_not eq []
      expect(r.limit_restriction.activated_at).to eq nil
    end

    context 'when previous limit restrictions do exist' do
      let!(:previous_lr) do
        create(
          :limit_restriction,
          creator: user,
          limited_object: limited_object,
          amount_in_cents: 6_000_000,
          activated_at: 2.days.ago,
          deactivated_at: 1.days.ago
        )
      end

      it 'rollsback to previous limit if new limit cannot be activated' do
        limit_restriction.update(deactivated_at: 1.days.ago)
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
                 'limit creation failed and rollback to last limit was successful'
             }
           ]
        expect(previous_lr.reload.deactivated_at).to eq nil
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

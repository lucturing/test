require 'rails_helper'

RSpec.describe Limits::Activator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limited_object) { create(:card, account: account) }

  let(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      limited_object: limited_object,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: Time.now,
      deactivate_on: '2021-08-01'
    )
  end

  let(:limit_restriction) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi',
      limited_object: limited_object,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  let(:limit_restriction2) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi2',
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  let(:limit_restriction3) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi3',
      limited_object: limited_object,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activated_at: nil,
      activate_on: 2.days.ago,
      deactivate_on: 1.days.ago,
      deactivated_at: 1.days.ago
    )
  end

  let(:limit_restriction4) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi',
      limited_object: limited_object,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activated_at: '2021-06-02',
      activate_on: 1.days.ago,
      deactivate_on: 2.days.from_now
    )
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
          params: params, limit_restriction: limit_restriction2
        )
      r.process
      expect(r.errors).to_not eq []
      expect(r.limit_restriction.activated_at).to eq nil
    end

    context 'when previous limit restrictions do exist' do
      let!(:last_lr) do
        LimitRestriction.create!(
          creator: user,
          creator_notes: 'hiiiiii',
          limited_object: limited_object,
          limit_type: params.limit_type,
          amount_in_cents: params.amount_in_cents,
          period: params.period,
          activated_at: nil,
          activate_on: 2.days.ago,
          deactivate_on: 1.days.ago,
          deactivated_at: 1.days.ago
        )
      end
      it 'rollsback to previous limit if new limit cannot be activated' do
        r =
          described_class.new(
            params: params, limit_restriction: limit_restriction3
          )
        r.process
        expect(r.errors).to eq [
             {
               field: 'limited_object_id',
               error:
                 'limit creation failed and rollback to last limit was successful'
             }
           ]
        expect(r.limit_restriction.activated_at).to eq limit_restriction3
             .activated_at
        expect(limit_restriction4.activated_at).to eq '2021-06-02'
      end
    end

    context 'when previous limit restrictions do exist' do
      it 'returns an error if the last lr cannot be reactivated' do
        r =
          described_class.new(
            params: params, limit_restriction: limit_restriction3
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

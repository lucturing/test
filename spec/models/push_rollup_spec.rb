# == Schema Information
#
# Table name: push_rollups
#
#  id              :bigint           not null, primary key
#  delivered_at    :datetime
#  delivered_body  :string
#  delivered_meta  :jsonb            not null
#  delivered_title :string
#  enqueued_at     :datetime
#  event           :string           not null
#  status          :string           default("pending"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  user_id         :integer          not null
#
# Indexes
#
#  index_push_rollups_on_event    (event)
#  index_push_rollups_on_user_id  (user_id)
#

require 'rails_helper'

RSpec.describe PushRollup, type: :model do
  describe '#enqueue_for_delivery' do
    let!(:rollup) { create(:push_rollup) }

    it 'updates the rollup status' do
      expect(rollup.status).to_not eq 'enqueued'
      rollup.enqueue_for_delivery
      expect(rollup.status).to eq 'enqueued'
    end

    it 'uses the scheduler to enqueue the rollup' do
      expect(PushNotifications::RollupScheduler).to receive(:new).with(push_rollup: rollup).and_call_original
      expect_any_instance_of(PushNotifications::RollupScheduler).to receive(:enqueue).and_call_original
      rollup.enqueue_for_delivery
    end

    it 'optionally takes a deliver at time and proxies to the scheduler' do
      t = 10.minutes.from_now
      expect_any_instance_of(
        PushNotifications::RollupScheduler
      ).to receive(:enqueue).with(deliver_at: t)
      rollup.enqueue_for_delivery(deliver_at: t)
    end
  end

  describe '#user_should_receive?' do
    it 'returns true for a non transaction_update event type ' do
      rollup = create(:push_rollup, event: 'normal update')
      expect(rollup.user_should_receive?).to eq true
    end

    context 'admin only events' do
      let(:rollup) { build(:push_rollup) }

      PushRollup::ADMIN_ONLY_EVENTS.map do |evt|
        it 'returns false for non admins' do
          rollup.event = evt
          expect(rollup.user_should_receive?).to eq false
        end

        it 'returns true for admins' do
          rollup.user.add_role(:admin)
          rollup.event = evt
          expect(rollup.user_should_receive?).to eq true
        end
      end
    end
  end

  describe '#deliver' do
    let!(:rollup) { create(:push_rollup) }
    let!(:token) { create(:device_token, user: rollup.user) }

    context 'no events associated' do
      it 'returns nil without calling to deliver the message' do
        expect_any_instance_of(ExpoAdapter).to_not receive(:deliver)
        expect(rollup.deliver).to eq nil
      end
    end

    context 'with events' do
      let!(:event) { create(:push_event, push_rollup: rollup) }

      it 'returns nil if the status is not deliverable' do
        expect(rollup.deliver).to eq nil
        expect_any_instance_of(ExpoAdapter).to_not receive(:deliver)
      end

      context 'when the user should receive' do
        it 'calls to ExpoAdapter to handle delivery' do
          expect(rollup).to receive(:meta).and_return({ dog: 'cat' })
          rollup.enqueue_for_delivery
          expect(rollup.status).to eq 'enqueued'
          expect(rollup.expo_adapter).to receive(:deliver).with(
            token: rollup.user.push_tokens.first,
            title: rollup.title,
            body: rollup.body,
            type: rollup.event,
            rollup: rollup,
            data: { 'dog' => 'cat' }
          ).and_return false
          rollup.deliver
        end

        it 'updates the status to delivered if delivery is successful' do
          allow(rollup.expo_adapter).to receive(:deliver).and_return true
          rollup.enqueue_for_delivery
          rollup.deliver
          expect(rollup.status).to eq 'delivered'
          expect(rollup.delivered_at).to_not eq nil
        end

        it 'updates the status to failed if delivery is unsuccessful' do
          allow(rollup.expo_adapter).to receive(:deliver).and_return false
          rollup.enqueue_for_delivery
          rollup.deliver
          expect(rollup.status).to eq 'failed'
          expect(rollup.delivered_at).to_not eq nil
        end
      end

      context 'when the user should not receive' do
        it 'does not deliver and sets status to skpped' do
          expect(rollup).to receive(:user_should_receive?).and_return false
          expect(rollup.expo_adapter).to_not receive(:deliver)
          rollup.enqueue_for_delivery
          rollup.deliver
          expect(rollup.status).to eq 'skipped'
          expect(rollup.delivered_at).to_not eq nil
        end
      end
    end
  end
end

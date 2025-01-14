require 'rails_helper'

describe Mutations::CreateAnalyticsEvent do
  describe '#resolve' do
    context 'with an authenticated user' do
      let!(:user) { create(:user) }
      let(:ctx) do
        {
          current_user: user,
          app_version: '1.2.3',
          request_ip: '12.345.678.90'
        }
      end
      let(:subject) do
        described_class.new(object: nil, context: ctx, field: nil)
      end

      it 'expects a name at the minimum' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(name: 'event') }.to_not raise_error
      end

      it 'creates an AnalyticsEvent record' do
        expect { subject.resolve(name: 'event') }.to change(
          AnalyticsEvent,
          :count
        ).by(1)
      end

      it 'defaults the target to system' do
        subject.resolve(name: 'event')
        expect(AnalyticsEvent.last.target).to eq 'system'
      end

      it 'updates the user with the last_ip and last_app_version' do
        expect do
          subject.resolve(name: 'event')
        end
          .to(
            change { [user.reload.last_ip, user.last_app_version] }
              .from([nil, nil])
              .to(['12.345.678.90', 123])
          )
      end

      it 'sets the correct information if provided' do
        expect do
          subject.resolve(
            name: 'event',
            source: 'rspec',
            target: 'mixpanel',
            data: { foo: 'bar' }.to_json
          )
        end.to change(AnalyticsEvent, :count).by(1)
        expect(ProductTestEvent.count).to eq 0
        event = AnalyticsEvent.last
        expect(event.name).to eq 'event'
        expect(event.source).to eq 'rspec'
        expect(event.target).to eq 'mixpanel'
        expect(event.data).to eq({ 'foo' => 'bar' })
      end

      context 'with product test' do
        let(:test) do
          create :product_test, :active, scope: :user, name: 'super-test-5000'
        end
        let!(:assignment) do
          create :product_test_assignment, participant: user, product_test: test
        end

        it 'creates a product test event if provided a product_test_name' do
          expect do
            subject.resolve(
              name: 'event',
              source: 'rspec',
              target: 'mixpanel',
              product_test_name: 'super-test-5000',
              data: { foo: 'bar', interaction: 'boop' }.to_json
            )
          end.to(change { ProductTestEvent.count })

          analytic_event = AnalyticsEvent.last
          expect(analytic_event).to have_attributes(
            name: 'event',
            source: 'rspec',
            target: 'mixpanel',
            data: {
              'foo' => 'bar',
              'interaction' => 'boop'
            }
          )
          test_event = ProductTestEvent.last
          expect(test_event).to have_attributes(
            product_test: test,
            participant: user,
            event: 'event',
            variant: assignment.variant,
            interaction: 'boop',
            data: {
              'foo' => 'bar',
              'interaction' => 'boop'
            }
          )
        end
      end
    end
  end
end

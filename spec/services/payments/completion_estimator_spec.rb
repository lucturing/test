require 'rails_helper'

RSpec.describe Payments::CompletionEstimator do
  subject do
    described_class.new(send_on: send_on, payment_method: payment_method)
  end

  describe '#to_hash' do
    before { Timecop.freeze(datetime) }
    after { Timecop.return }

    context 'a bill payment' do
      let(:payment_method) { described_class::BILL_PAYMENT }

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-09'),
            to: Date.parse('2020-06-22')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-12'),
            to: Date.parse('2020-06-25')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2020-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-07-03') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-07-13'),
            to: Date.parse('2020-07-24')
          )
        end
      end
    end

    context 'a standard ACH' do
      let(:payment_method) { described_class::ACH_STANDARD }

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-03'),
            to: Date.parse('2020-06-04')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-08'),
            to: Date.parse('2020-06-09')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-02') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2019-07-05'),
            to: Date.parse('2019-07-08')
          )
        end
      end
    end

    context 'a sameday ACH' do
      let(:payment_method) { described_class::ACH_SAMEDAY }

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-01'),
            to: Date.parse('2020-06-03')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-04'),
            to: Date.parse('2020-06-08')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2019-07-05'),
            to: Date.parse('2019-07-09')
          )
        end
      end
    end

    context 'a wire' do
      let(:payment_method) { described_class::WIRE }

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-01'),
            to: Date.parse('2020-06-02')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-05') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2020-06-05'),
            to: Date.parse('2020-06-08')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-03') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            from: Date.parse('2019-07-03'),
            to: Date.parse('2019-07-05')
          )
        end
      end
    end
  end
end

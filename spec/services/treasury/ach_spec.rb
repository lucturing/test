require 'rails_helper'

RSpec.describe Treasury::Ach do
  describe '.next_standard_time' do
    it 'returns the expected next window' do
      expected = Time.parse('2020-07-10 08:30:00 PST')
      Timecop.freeze(expected - 5.hours) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is sunday' do
      expected = Time.parse('2020-07-6 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-07-5 08:30:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is saturday' do
      expected = Time.parse('2020-07-6 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-07-4 08:30:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday at the same time as the window' do
      expected = Time.parse('2020-07-6 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 08:30:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday after the window' do
      expected = Time.parse('2020-07-6 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 12:00:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday before the window' do
      expected = Time.parse('2020-07-3 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 08:00:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window for Thursday Thanksgiving (Nov 26th) 2020' do
      expected = Time.parse('2020-11-27 08:30:00 PST')
      Timecop.freeze(Time.parse('2020-11-26 08:30:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end
  end
end

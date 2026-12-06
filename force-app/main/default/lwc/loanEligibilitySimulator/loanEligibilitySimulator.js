import { LightningElement, api, wire } from 'lwc';
import getApplicationFinancials from '@salesforce/apex/LoanEligibilityController.getApplicationFinancials';

export default class LoanEligibilitySimulator extends LightningElement {
    @api recordId;

    loanAmount = 500000;
    tenureMonths = 36;
    interestRate = 11.5;
    monthlyIncome = 75000;
    existingEmi = 5000;
    creditScore = 750;
    errorMessage;

    @wire(getApplicationFinancials, { recordId: '$recordId' })
    wiredFinancials({ error, data }) {
        if (data) {
            this.loanAmount = data.requestedAmount;
            this.tenureMonths = data.tenureMonths;
            this.interestRate = data.interestRate;
            this.monthlyIncome = data.monthlyIncome;
            this.existingEmi = data.existingEmi;
            this.creditScore = data.creditScore;
            this.errorMessage = undefined;
        } else if (error) {
            this.errorMessage = error.body ? error.body.message : 'Unable to load application financials.';
        }
    }

    handleAmountChange(event) {
        this.loanAmount = Number(event.target.value);
    }

    handleTenureChange(event) {
        this.tenureMonths = Number(event.target.value);
    }

    handleRateChange(event) {
        this.interestRate = Number(event.target.value);
    }

    get monthlyRate() {
        return this.interestRate / 12 / 100;
    }

    get calculatedEmi() {
        const p = this.loanAmount;
        const r = this.monthlyRate;
        const n = this.tenureMonths;
        if (!p || !n) return 0;
        if (r === 0) return Math.round(p / n);
        const factor = Math.pow(1 + r, n);
        return Math.round((p * r * factor) / (factor - 1));
    }

    get projectedDtiPercent() {
        if (!this.monthlyIncome || this.monthlyIncome <= 0) return 0;
        const totalObligations = Number(this.existingEmi) + Number(this.calculatedEmi);
        return ((totalObligations / this.monthlyIncome) * 100).toFixed(1);
    }

    get maxEligibleAmount() {
        if (!this.monthlyIncome || this.monthlyIncome <= 0) return 0;
        const maxPermissibleEmi = Math.max(0, (this.monthlyIncome * 0.50) - Number(this.existingEmi));
        const r = this.monthlyRate;
        const n = this.tenureMonths;
        if (r === 0) return Math.round(maxPermissibleEmi * n);
        const factor = Math.pow(1 + r, n);
        return Math.round((maxPermissibleEmi * (factor - 1)) / (r * factor));
    }

    get riskStatusLabel() {
        const dti = Number(this.projectedDtiPercent);
        if (this.creditScore >= 750 && dti <= 35) {
            return 'LOW RISK — Pre-Qualified';
        }
        if (this.creditScore >= 680 && dti <= 50) {
            return 'MEDIUM RISK — Standard Underwriting';
        }
        return 'HIGH RISK — Exceeds Policy Thresholds';
    }

    get riskBadgeClass() {
        const dti = Number(this.projectedDtiPercent);
        if (this.creditScore >= 750 && dti <= 35) {
            return 'slds-badge slds-theme_success';
        }
        if (this.creditScore >= 680 && dti <= 50) {
            return 'slds-badge slds-theme_warning';
        }
        return 'slds-badge slds-theme_error';
    }
}
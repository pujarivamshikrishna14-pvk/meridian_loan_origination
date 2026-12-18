/** Central configuration; no bureau callout is enabled by default. */
public class MeridianPolicy {
    public static Loan_Policy_Config__mdt config() {
        Loan_Policy_Config__mdt value = Loan_Policy_Config__mdt.getInstance('Default');
        if (value == null) throw new PolicyException('Meridian default loan policy is missing.');
        return value;
    }
    public class PolicyException extends Exception {}
}

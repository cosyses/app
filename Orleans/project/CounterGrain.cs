namespace App;

public interface ICounterGrain : IGrainWithStringKey
{
    Task<int> Increment();
}

/// <summary>Counts in memory, until the application is restarted</summary>
public class CounterGrain : Grain, ICounterGrain
{
    private int count;

    public Task<int> Increment() => Task.FromResult(++count);
}

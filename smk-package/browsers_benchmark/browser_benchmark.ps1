param (
    [Parameter(Mandatory=$true)]
    [ValidateSet('edge', 'chrome', 'firefox')]
    [string]$browser
)

$browser_cmd = $browser
if ($browser -eq 'edge') {
    $browser_cmd = 'iexplore'
} 

$urls = @(
    'https://www.google.com/', 
    'https://www.bing.com/?toWww=1',
    'https://mail.google.com/mail/u/0/?hl=en-GB#inbox', 
    'https://www.microsoft365.com/?auth=2', 
    'https://habr.com/ru/feed/', 
    'https://habr.com/ru/articles/905582/', 
    'https://habr.com/ru/news/905580/', 
    'https://habr.com/ru/companies/otus/articles/905062/', 
    'https://habr.com/ru/news/905578/', 
    'https://habr.com/ru/articles/903738/', 
    'https://www.youtube.com/'
    )

foreach ($url in $urls) {
    & cmd /c "start $browser_cmd $url"
}
import sys,os,random
d=sys.argv[1]; os.makedirs(d,exist_ok=True); r=random.Random(7)
names="amine salma yassine ines omar rania hedi nour karim leila sami dorra".split()
with open(d+"/people.csv","w") as f:
    f.write("id,name,city,department,age\n")
    for i,n in enumerate(names,1): f.write(f"{i},{n},{r.choice(['Sfax','Tunis','Sousse','Gabes'])},{r.choice(['network','security','web','support'])},{r.randint(21,48)}\n")
ips=[f"192.0.2.{r.randint(2,250)}" for _ in range(9)]; bad="203.0.113.66"
with open(d+"/auth.log","w") as f:
    s=8*3600
    for i in range(240):
        s+=r.randint(3,90); t=f"Dec 14 {s//3600:02d}:{s//60%60:02d}:{s%60:02d}"; p=r.randint(900,9000); port=r.randint(30000,60000)
        if r.random()<.55: u=r.choice(["root","admin","test","oracle","ubuntu"]); f.write(f"{t} lab sshd[{p}]: Failed password for {'invalid user ' if u!='root' else ''}{u} from {bad if r.random()<.7 else r.choice(ips)} port {port} ssh2\n")
        else: f.write(f"{t} lab sshd[{p}]: Accepted password for {r.choice(names)} from {r.choice(ips)} port {port} ssh2\n")
with open(d+"/access.log","w") as f:
    s=9*3600
    for i in range(300):
        s+=r.randint(1,60); q=r.choice(["/","/","/index.html","/login","/admin","/images/logo.png","/api/users","/etc/passwd"]); c=404 if q=="/etc/passwd" else 403 if q=="/admin" else r.choice([200,200,200,304,500])
        f.write(f'{r.choice(ips+[bad]*3)} - - [14/Dec/2026:{s//3600:02d}:{s//60%60:02d}:{s%60:02d} +0100] "GET {q} HTTP/1.1" {c} {r.randint(120,9000)}\n')
open(d+"/README","w").write("""Sample files, all invented.

people.csv   a small table       cut -d, -f2,3 people.csv
auth.log     ssh logins          grep Failed auth.log | wc -l
access.log   web server requests awk '{print $1}' access.log | sort | uniq -c | sort -rn
""")

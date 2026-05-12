create database social_network;
use social_network;

create table users(
    user_id int primary key auto_increment,
    username varchar(50) unique,
    password varchar(255),
    email varchar(100) unique,
    created_at datetime default current_timestamp
);

create table posts(
    post_id int primary key auto_increment,
    user_id int,
    content text,
    like_count int default 0,
    comment_count int default 0,
    created_at datetime default current_timestamp,

    foreign key(user_id) references users(user_id)
);

alter table posts
add fulltext(content);

create table comments(
    comment_id int primary key auto_increment,
    post_id int,
    user_id int,
    content text,
    created_at datetime default current_timestamp,
    foreign key(post_id) references posts(post_id),
    foreign key(user_id) references users(user_id)
);

create table likes(
    like_id int primary key auto_increment,
    user_id int,
    post_id int,
    created_at datetime default current_timestamp,

    unique(user_id,post_id),

    foreign key(user_id) references users(user_id),
    foreign key(post_id) references posts(post_id)
);

create table friends(
    friendship_id int primary key auto_increment,
    user_id int,
    friend_id int,
    status varchar(20),
    created_at datetime default current_timestamp,

    foreign key(user_id) references users(user_id),
    foreign key(friend_id) references users(user_id)
);

create table post_logs(
    log_id int primary key auto_increment,
    post_id int,
    post_content text,
    deleted_at datetime default current_timestamp
);

insert into users(username,password,email) values
('an','123','an@gmail.com'),
('binh','123','binh@gmail.com'),
('cuong','123','cuong@gmail.com');

insert into posts(user_id,content) values
(1,'xin chao moi nguoi'),
(2,'toi dang hoc mysql'),
(3,'trigger kho qua');

insert into comments(post_id,user_id,content) values
(1,2,'hay qua'),
(1,3,'toi dong y'),
(2,1,'mysql vui');

insert into likes(user_id,post_id) values
(1,2),
(2,1),
(3,1);

insert into friends(user_id,friend_id,status) values
(1,2,'accepted'),
(2,3,'pending');

create view view_user_info as
select
    user_id,
    username,
    email,
    created_at
from users;

delimiter $$
create procedure sp_add_user(
    in p_username varchar(50),
    in p_password varchar(255),
    in p_email varchar(100)
)
begin
    if exists(
        select *
        from users
        where username = p_username
    ) then
        signal sqlstate '45000'
        set message_text = 'username da ton tai';
    end if;
    if exists(
        select *
        from users
        where email = p_email
    ) then
        signal sqlstate '45000'
        set message_text = 'email da ton tai';
    end if;

    insert into users(username,password,email)
    values(p_username,p_password,p_email);

end $$
delimiter ;


delimiter $$
create trigger tg_after_like_insert
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end $$
delimiter ;


delimiter $$
create trigger tg_after_like_delete
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;
end $$
delimiter ;


delimiter $$
create trigger tg_after_comment_insert
after insert on comments
for each row
begin
    update posts
    set comment_count = comment_count + 1
    where post_id = new.post_id;
end $$
delimiter ;


delimiter $$
create trigger tg_after_comment_delete
after delete on comments
for each row
begin
    update posts
    set comment_count = comment_count - 1
    where post_id = old.post_id;
end $$
delimiter ;


delimiter $$
create procedure sp_user_activity_report()
begin
    select
        users.user_id,
        users.username,
        count(distinct posts.post_id) as total_post,
        count(distinct likes.like_id) as total_like,
        count(distinct comments.comment_id) as total_comment
    from users
    left join posts
    on users.user_id = posts.user_id
    left join likes
    on users.user_id = likes.user_id
    left join comments
    on users.user_id = comments.user_id
    group by users.user_id;
end $$
delimiter ;


delimiter $$
create procedure sp_delete_user(
    in p_user_id int
)
begin
    start transaction;
    delete from likes
    where user_id = p_user_id;
    delete from comments
    where user_id = p_user_id;
    delete from friends
    where user_id = p_user_id
    or friend_id = p_user_id;
    delete from posts
    where user_id = p_user_id;
    delete from users
    where user_id = p_user_id;
    commit;
end $$
delimiter ;


delimiter $$
create trigger tg_before_friend_insert
before insert on friends
for each row
begin
    if new.user_id = new.friend_id then
        signal sqlstate '45000'
        set message_text = 'khong duoc tu ket ban';
    end if;
    if exists(
        select *
        from friends
        where user_id = new.user_id
        and friend_id = new.friend_id
    ) then
        signal sqlstate '45000'
        set message_text = 'da ton tai';
    end if;
    if exists(
        select *
        from friends
        where user_id = new.friend_id
        and friend_id = new.user_id
    ) then
        signal sqlstate '45000'
        set message_text = 'da co loi moi nguoc';
    end if;
end $$
delimiter ;


delimiter $$
create trigger tg_after_post_delete
after delete on posts
for each row
begin
    insert into post_logs(post_id,post_content,deleted_at)
    values(old.post_id,old.content,now());
end $$
delimiter ;

